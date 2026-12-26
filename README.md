# openskill

AI 코딩 툴(Claude, Codex, Gemini, Antigravity, Cline, Cursor)에 **같은 스킬을 한 번에 설치**해 주는 저장소입니다.

> **스킬이란?** AI 에이전트가 읽고 따르는 작업 설명서입니다. 예를 들어 "코드를 쓰기 전에 계획부터 세워라", "다이어그램은 이렇게 그려라" 같은 내용이 들어 있습니다.

## 한눈에 보기

1. 이 저장소를 받아 둡니다(위치는 어디든 상관없습니다).
   ```bash
   git clone https://github.com/trhezilnuk-git/openskill.git
   ```
2. 그 폴더에서 AI 툴에 **"스킬 설치해줘"** 라고 말합니다. 설치 도우미가 들어가고 사용법을 안내받습니다(처음 한 번).
3. 스킬을 쓸 프로젝트 폴더로 이동해 다시 **"스킬 설치해줘"** 라고 말합니다. AI가 고르는 화면을 열어 줍니다. 화면에서 고르기만 하면 됩니다.
4. AI가 설치하고, 잘 설치됐는지 확인한 뒤 보고서를 남깁니다.

## 알아 두면 좋은 말

| 말 | 뜻 |
|----|----|
| **전역** | 내 컴퓨터의 **모든 프로젝트**에서 쓸 수 있게 설치합니다. |
| **지역** | **지금 열어 둔 프로젝트에서만** 쓰도록 설치합니다. |
| **미설치** | 설치하지 않습니다(기본값). |
| **도구** | 스킬이 아닌 별도 프로그램입니다(예: 터미널 도구, 리뷰 봇). `설치` / `미설치`만 고릅니다. |
| **링크** | 스킬 파일을 툴마다 복사하지 않고 원본 하나를 바로가기로 연결합니다. 원본을 고치면 모든 툴에 바로 반영됩니다. |

## 사용 방법

| | 어디서 | AI에게 할 말 | 무엇을 하나 |
|---|--------|--------------|-------------|
| ① 처음 한 번 | **clone한 이 저장소 폴더** | `스킬 설치해줘` | 설치 도우미 스킬 `openskill`을 넣고 사용법을 안내 (스킬은 아직 설치하지 않음) |
| ② 프로젝트마다 | **스킬을 쓸 프로젝트 폴더** | `스킬 설치해줘` | 설치 도우미가 스킬을 고르게 하고 설치 |

같은 말이지만 **여는 폴더에 따라 하는 일이 다릅니다.**

### ① 처음 한 번: 저장소 폴더에서 설치 도우미 넣기

이 저장소를 clone한 폴더에서 AI 툴(Claude Code, Codex 등)을 열고 `스킬 설치해줘`라고 말합니다.

1. AI가 `bootstrap.sh`를 실행해 설치 도우미 스킬 `openskill`을 설치된 모든 AI 툴에 넣습니다.
2. AI가 사용법을 안내합니다: "스킬을 설치할 프로젝트 폴더로 이동해서 `스킬 설치해줘`라고 하세요."

AI 없이 직접 해도 됩니다: 이 저장소 폴더에서 `./bootstrap.sh`를 실행합니다.

### ② 프로젝트마다: 프로젝트 폴더에서 스킬 설치

**스킬을 쓰고 싶은 프로젝트 폴더**로 이동해 AI 툴을 열고 `스킬 설치해줘`라고 말합니다. ①에서 넣은 설치 도우미가 이 말을 알아듣고 설치를 진행합니다. 전역으로 고른 스킬은 모든 프로젝트에서 보이므로, 다른 프로젝트에서는 보통 그 프로젝트에만 쓸 `지역` 스킬만 더 고르면 됩니다.

AI는 다음 순서로 진행합니다. 중요한 단계마다 승인을 받으므로 마음대로 설치하지 않습니다.

1. **어떤 AI 툴에 설치할지** 묻습니다. 컴퓨터에 깔린 툴만 보여 줍니다.
2. **고르는 화면(`picker.html`)이 열립니다.** `/openskill`은 저장소 폴더에서도 같은 화면을 엽니다. 용도별로 보고, 스킬은 전역 / 지역 / 미설치, 도구는 설치 / 미설치를 고릅니다. **이 선택으로 설치**를 누르면 `picker-selection.json`이 내려받아집니다. 채팅에 그 파일로 설치하라고 하면, 고른 범위대로 설정 파일을 만들고 설치를 진행합니다. 파일로 연 이 화면은 설치하지 않습니다. 화면에서 바로 설치하려면 아래 "웹으로 설치하기"를 씁니다.
3. 고른 내용을 표로 보여 주고 **확인을 받습니다.**
4. 실제로 설치하기 전에 **무엇을 할지 미리 보여 주고** 승인을 받습니다.
5. 설치한 뒤 툴마다 스킬이 보이는지 확인하고, `reports/` 폴더에 **설치보고서**를 남깁니다. 결과는 맞음 / 틀림 / 모름 셋 중 하나로만 적습니다.

고른 내용은 파일 두 개에 저장되므로, 다음에 설치할 때 다시 고르지 않아도 됩니다.

- 전역 선택(AI 툴, 전역 스킬, 도구): `~/.openskill/manifest-setup.local.md`
- 지역 선택(이 프로젝트의 스킬): `<프로젝트>/manifest-setup.local.md`

### 웹으로 설치하기 (AI 없이)

AI 없이 브라우저 화면에서 미리 보고 설치까지 할 수도 있습니다. **스킬을 쓸 프로젝트 폴더**에서 실행하세요.

1. 서버를 켭니다. 내 컴퓨터(`127.0.0.1`)에서만 열립니다.
   ```bash
   python3 /path/to/openskill/scripts/serve-picker.py
   ```
   `http://127.0.0.1:8765/ (project: ...) open: ~/.openskill/open-8765.html` 같은 줄이 나옵니다. 포트를 바꾸려면 `--port N`을 붙입니다.
2. 줄 끝의 파일을 엽니다.
   ```bash
   open ~/.openskill/open-8765.html
   ```
   브라우저에 고르는 화면이 뜹니다. 토큰이 든 주소는 이 파일에만 있으니, 주소를 직접 복사해 붙이지 말고 이 파일을 다시 여세요.
3. AI 툴과 스킬을 고르고 **미리보기**를 누릅니다. 설정 파일을 저장하고, 무엇이 바뀌는지 표로 보여 줍니다(아직 설치하지 않습니다). 마음에 안 들면 취소합니다. 취소하면 설정 파일이 미리보기 전으로 돌아갑니다.
4. 표가 맞으면 **이대로 설치**를 누릅니다. 끝나면 결과(성공 / 확인 필요 / 실패)가 보이고, 기록은 `reports/` 폴더에 남습니다.
5. 다 했으면 서버를 켠 터미널에서 `Ctrl-C`로 끕니다. 서버가 강제로 꺼졌다면 다시 켤 때 설정 파일이 미리보기 전으로 돌아갑니다.

웹에서 못 하는 일은 AI 대화(`스킬 설치해줘`)나 아래 직접 설치로 합니다: gstack·spec-kit·graphify 설치, 도구 설치, 받아 둔 저장소 최신화(`--update-clones`), 남은 링크 지우기(`--prune`), 초기화. 웹과 터미널은 같은 잠금을 쓰므로 동시에 설치하면 한쪽이 `다른 설치가 실행 중`으로 멈춥니다.

### 지우고 싶을 때

AI에게 **"스킬 초기화해줘"** 라고 말합니다. 무엇을 남길지 묻고, 지울 목록을 미리 보여 준 뒤 승인을 받고 지웁니다. 실제 파일은 바로 지우지 않고 `~/.openskill-backup/`으로 옮겨 두므로 되돌릴 수 있습니다.

### AI 없이 직접 설치하기 (고급)

```bash
R=/path/to/openskill
$R/bootstrap.sh                                         # 설치 도우미 스킬 넣기 (처음 한 번)
cp -n $R/manifest-setup.md ~/.openskill/manifest-setup.local.md  # 전역 선택 파일 만들고 체크
cd <프로젝트>
cp -n $R/manifest-setup.md manifest-setup.local.md      # 지역 선택 파일 만들고 체크
$R/install.sh --dry-run                  # 실행할 명령만 미리 보기
$R/install.sh [--update-clones]          # 설치 (--update-clones: 받아 둔 저장소 최신화)
$R/install.sh --link-only                # 설치는 건너뛰고 링크만 다시 만들기
$R/install.sh --prune                    # 선택에서 뺀 저장소의 남은 링크(STALE) 지우기
$R/uninstall.sh --dry-run --keep herdr --keep openskill   # 초기화 미리 보기
```

## 주의할 점

- 스킬 원본은 이 저장소의 `works/` 폴더에 받습니다. **이 저장소를 옮기거나 지우면 링크가 끊어집니다.** 옮겼다면 `bootstrap.sh`와 `install.sh --link-only`를 다시 실행하세요.
- 필요한 프로그램: `bash`, `git`, `python3`. 일부 항목은 `uv`나 Node.js도 필요합니다.
- Claude는 일부 스킬을 `claude plugin`으로 설치합니다. `claude` 명령이 없으면 스킬 파일만 연결하고, 훅·에이전트·명령은 빠집니다.
- 상태 폴더 이름이 `~/.openskill-install`에서 `~/.openskill`로 바뀌었습니다. 이미 쓰던 컴퓨터는 저장소를 갱신한 뒤 `./bootstrap.sh`를 한 번 다시 실행하면 파일과 링크가 함께 옮겨집니다.
- 이 저장소의 안내 문서(AGENTS.md)를 고친 뒤에는 `./bootstrap.sh`를 다시 실행해야 설치 도우미에 반영됩니다.

## 설치할 수 있는 스킬 (52개)

"범위"가 비어 있으면 전역·지역 어디든 설치할 수 있습니다. **보류**는 지금은 설치하지 않는 항목입니다. 자세한 설명과 설치 방법은 [manifest-skill-origin.md](manifest-skill-origin.md), 용도별 묶음은 [manifest-by-purpose.md](manifest-by-purpose.md)를 보세요.

| # | 이름 | 범위 | 이럴 때 씁니다 |
|---|------|------|----------------|
| 1 | [andrej-karpathy-skills](https://github.com/forrestchang/andrej-karpathy-skills) | | AI가 멋대로 짐작하거나, 부탁보다 많이 고치거나, 코드를 복잡하게 만드는 습관을 줄이고 싶을 때 |
| 2 | [gstack](https://github.com/garrytan/gstack) | 전역, Claude 전용 | 혼자서 기획 → 설계 → 리뷰 → 테스트 → 배포를 역할(CEO, 디자이너, QA 등)을 바꿔 가며 진행하고 싶을 때 |
| 3 | [spec-kit](https://github.com/github/spec-kit) | 지역, Claude 전용 | 코드보다 먼저 "무엇을 만들지" 문서로 합의하고 그대로 구현하고 싶을 때 |
| 4 | [superpowers](https://github.com/obra/superpowers) | | AI가 바로 코딩하지 않고 계획 → 테스트 → 디버깅 → 리뷰 순서를 지키게 하고 싶을 때 |
| 5 | [ECC](https://github.com/affaan-m/ECC) | | 스킬 280여 개와 에이전트·규칙을 한 번에 갖추고 싶을 때(관련 없는 99개는 빼고 설치) |
| 6 | [Understand-Anything](https://github.com/Egonex-AI/Understand-Anything) | | 처음 보는 코드를 그림(그래프)으로 둘러보며 구조를 파악하고 싶을 때 |
| 7 | [agentmemory](https://github.com/rohitg00/agentmemory) | 전역 | 여러 세션과 여러 AI 툴이 작업 기억을 함께 쓰게 하고 싶을 때(기억 서버를 직접 켜야 함) |
| 8 | [claude-mem](https://github.com/thedotmack/claude-mem) | | 새 세션이 지난 세션의 작업을 자동으로 이어받게 하고 싶을 때 |
| 9 | [diagram-design](https://github.com/cathrynlavery/diagram-design) | | 설명용 다이어그램(구조도, 흐름도 등 44종)을 HTML 파일 하나로 만들고 싶을 때 |
| 10 | [mattpocock-skills](https://github.com/mattpocock/skills) | | 큰 틀 없이 요구사항 캐묻기·테스트·리뷰 같은 작은 스킬만 골라 쓰고 싶을 때 |
| 11 | [caveman](https://github.com/JuliusBrussee/caveman) | | **[토큰 절약: 답변]** AI 답변이 너무 길 때. 결론부터 짧게 답하게 함(예: 63 → 20토큰) |
| 12 | [archify](https://github.com/tt-a1i/archify) | | 아이디어나 코드 구조를 클릭해 볼 수 있는 HTML 다이어그램으로 만들고 싶을 때 |
| 13 | [emilkowalski-skills](https://github.com/emilkowalski/skills) | | 애니메이션·그림자·테두리 같은 UI 디테일을 일정한 기준으로 맞추고 싶을 때 |
| 14 | [knowledge-work-plugins](https://github.com/anthropics/knowledge-work-plugins) | **보류** | 영업·법무·재무 같은 비개발 업무용. 11종 중 어떤 직무를 설치할지 아직 정하지 않음 |
| 15 | [billion-context](https://github.com/ranxianglei/billion-context) | **보류** | 아주 긴 세션을 이어 가는 대화 압축 도구. Claude 설정·훅·프록시를 바꿔서 보류 |
| 16 | [ui-ux-pro-max-skill](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill) | | 새 앱에 어울리는 스타일·색·글꼴 조합을 추천받고 싶을 때 |
| 17 | [web-design-guidelines](https://github.com/vercel-labs/agent-skills/tree/main/skills/web-design-guidelines) | | 만든 화면이 키보드로 쓰기 편한지, 접근성 문제가 없는지 점검하고 싶을 때 |
| 18 | [taste-skill](https://github.com/Leonxlnx/taste-skill) | | "감각 있게 해 줘" 같은 막연한 디자인 요청을 실제 화면으로 만들고 싶을 때 |
| 19 | [hallmark](https://github.com/Nutlope/hallmark) | | 방문자가 할 일에 맞춰 페이지를 만들고, 테마 50개 중 재료를 고른 뒤 AI 표식을 검사하고 싶을 때 |
| 20 | [impeccable](https://github.com/pbakaus/impeccable) | | 화면이 어색한데 이유를 모를 때. 글꼴·여백·대비를 진단해 고칠 점을 알려 줌 |
| 21 | [frontend-design](https://github.com/anthropics/skills/tree/main/skills/frontend-design) | | 새 화면의 글꼴과 색을 기본값이 아니라 의도해서 정하고 싶을 때(Anthropic 공식) |
| 22 | [pstack](https://github.com/cursor/plugins/tree/main/pstack) | | 큰 조사·버그 수정·리팩터링을 여러 에이전트로 깊게 돌리고 싶을 때(토큰을 많이 씀) |
| 23 | [find-skills](https://github.com/vercel-labs/skills/tree/main/skills/find-skills) | | "이런 일 하는 스킬 있어?"라고 물어서 새 스킬을 찾고 싶을 때 |
| 24 | [ponytail](https://github.com/DietrichGebert/ponytail) | | **[토큰 절약: 코드]** AI가 코드를 필요 이상으로 많이 쓸 때. 가장 작은 변경을 고르게 함 |
| 25 | [Continuous-Claude-v3](https://github.com/parcadei/Continuous-Claude-v3) | **보류** | 세션 상태를 이어 가는 통합 환경. `~/.claude` 전체를 바꾸고 Docker DB가 필요해 보류 |
| 26 | [asd-ste100-skill](https://github.com/danyuchn/asd-ste100-skill) | | AI가 읽을 영어 문장(오류 메시지, 프롬프트 등)을 오해 없게 단순한 영어로 고치고 싶을 때 |
| 27 | [graphify](https://github.com/Graphify-Labs/graphify) | Claude 전용 | 코드·문서를 지도로 만들어 "이 함수는 어디서 불리나?" 같은 질문에 답하게 하고 싶을 때 |
| 28 | [context-mode](https://github.com/mksglu/context-mode) | | **[토큰 절약: 도구 출력]** 로그·웹페이지 같은 긴 출력이 대화를 금방 채울 때. 결과만 남김(예: 315KB → 5.4KB) |
| 29 | [onyx](https://github.com/onyx-dot-app/onyx) | | 사내 문서·지식 베이스(Confluence, Slack, Google Drive 등)를 검색·질의하고 싶을 때(`onyx-cli`) |
| 30 | [last30days-skill](https://github.com/mvanhorn/last30days-skill) | | Reddit, X, YouTube, HN 등 10개 이상 출처에서 최근 30일간의 여론·반응을 수집·채점해 브리핑하고 싶을 때 |
| 31 | [claude-kit](https://github.com/johnnyvizz/claude-kit) | Claude 전용 | 계획·리뷰는 세션 모델이, 구현은 티어별 워커 에이전트가 맡는 흐름(`/savvy-flow:savvy-flow <작업>`)을 쓰고, 진행 바와 에이전트 패널(`/agents-info`)로 진행을 보고 싶을 때 |
| 32 | [astryx](https://github.com/meta/astryx) | | React 19 앱 UI를 Meta 디자인 시스템 부품으로 맞추고, CLI·MCP로 부품 문서를 읽게 하고 싶을 때 |
| 33 | [21st-dev](https://github.com/21st-dev/claude-code-plugin) | | React·shadcn 부품과 템플릿을 21st.dev에서 찾아 고르고 코드를 가져오게 하고 싶을 때 |
| 34 | [hairline](https://github.com/lucasmarkes/hairline) | | 포인터에 반응하는 등각 선 그림 33개, 또는 새 그림·SVG를 그 스타일로 만들고 싶을 때 |
| 35 | [unslop](https://github.com/heydamir/unslop) | | UI·프론트. 완성된 화면의 AI 티를 찾아 간격부터 움직임까지 9단계로 다시 만들고 싶을 때 |
| 36 | [univer](https://github.com/dream-num/skills) | | UI·프론트. 서비스 안에 표·문서 편집기를 넣을 때. 링크는 엔진이 아니라 `build-with-univer` |
| 37 | [modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance) | | 코딩 지침. HTML·CSS·클라이언트 JS를 짜기 전에 Chrome·Edge·Firefox·MDN 안내를 읽게 할 때 |
| 38 | [ag-ui](https://github.com/ag-ui-protocol/ag-ui) | | 에이전트 실행. 웹·모바일·터미널·Slack에 같은 이벤트 규격을 쓸 때. 설치 스킬은 .NET용 |
| 39 | [plannotator](https://github.com/backnotprop/plannotator) | | 에이전트 실행. 계획·스펙·diff에 브라우저 메모를 달아 되돌릴 때. 바이너리·훅은 수동 |
| 40 | [chrome-devtools-mcp](https://github.com/ChromeDevTools/chrome-devtools-mcp) | | 테스트·브라우저. 라이브 Chrome에서 성능 추적·디버깅·자동화를 맡길 때 |
| 41 | [claude-code-setup](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/claude-code-setup) | | 코드베이스에 맞는 Claude Code 훅·스킬·MCP를 추천받고 싶을 때. 파일을 고치지 않음 |
| 42 | [openui](https://github.com/thesysdev/skills/tree/main/skills/openui) | | 모델 답을 글 대신 스트리밍 화면(웹·iOS·Android·채팅 카드)으로 만들고 싶을 때. 엔진이 아니라 스킬 폴더를 링크 |
| 43 | [openworker](https://github.com/andrewyng/openworker) | | 자기 앱에 도구 호출·승인·세션이 있는 에이전트 루프를 넣고 싶을 때. 데스크톱 앱은 따로 받음 |
| 44 | [orca](https://github.com/stablyai/orca) | | Claude Code·Codex를 한 화면의 여러 작업 트리에서 돌리고, 원격 머신에서 이어 가고 싶을 때. 앱은 수동 |
| 45 | [pptx](https://github.com/anthropics/skills/tree/main/skills/pptx) | | `.pptx`·`.potx`를 만들거나 읽고 고치고 싶을 때(Anthropic 공식). 링크는 `skills/pptx`만. 공식 플러그인은 xlsx·docx·pdf도 설치함 |
| 46 | [remotion-skills](https://github.com/remotion-dev/skills) | | 말로 설명해 React 코드로 영상을 만들고 싶을 때(Remotion 공식). 직원 4명 이상 영리 조직은 유료 |
| 47 | [skill-creator](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/skill-creator) | | 반복 작업을 스킬로 만들고 평가로 다듬고 싶을 때(Anthropic 공식) |
| 48 | [claude-trading-skills](https://github.com/tradermonty/claude-trading-skills) | | 개인 투자자의 시장 점검·매매 일지·백테스트. 스킬 80여 개, 투자 자문 아님 |
| 49 | [ffmpeg-skill](https://github.com/kajisho5/ffmpeg-skill) | | 찍어 둔 영상을 내 컴퓨터에서 자르고 자막을 넣고 싶을 때. FFmpeg는 따로 설치 |
| 50 | [rust-anything](https://github.com/erkamyaman/rust-anything) | | 느린 프로그램을 원본과 비교하며 조금씩 Rust로 옮기고 싶을 때. CLI는 따로 설치 |
| 51 | [pctf-prompt](https://github.com/trhezilnuk-git/pctf-prompt/tree/main/skills/pctf-prompt) | | 여러 단계 작업을 계획 파일과 단계별 문서를 남기며 자율로 진행시키거나, 프롬프트를 역할·맥락·작업·형식 틀로 쓰고 싶을 때. 모든 요청에 먼저 적용됨 |
| 52 | [agent-harness](https://github.com/trhezilnuk-git/agent-harness) | 비공개 | 요청 하나를 Head 에이전트가 받아 기획·개발·검증 등 역할 에이전트를 herdr·Orca 터미널에 띄워 팀처럼 지휘하게 하고 싶을 때. 저장소 clone 권한 필요 |

## 설치할 수 있는 도구 (30개)

도구는 스킬이 아닌 별도 프로그램입니다. 고르면 AI가 승인을 받고 각 도구의 설치 방법대로 설치합니다. 자세한 내용은 [manifest-tool-origin.md](manifest-tool-origin.md)를 보세요.

| # | 이름 | 이럴 때 씁니다 |
|---|------|----------------|
| 1 | [claude-plugins-official](https://github.com/anthropics/claude-plugins-official) | Anthropic 공식 Claude 플러그인 목록. 기본으로 들어 있어 따로 설치할 것 없음 |
| 2 | [vercel-labs-skills](https://github.com/vercel-labs/skills) | 명령 한 줄(`npx skills`)로 여러 AI 툴에 스킬을 설치하는 프로그램 |
| 3 | [pr-agent](https://github.com/The-PR-Agent/pr-agent) | GitHub PR에 AI가 자동으로 리뷰·설명·개선 제안을 달게 하고 싶을 때(API 키 필요) |
| 4 | [open-code-review](https://github.com/alibaba/open-code-review) | 보안 취약점 같은 규칙 검사와 AI 리뷰를 합쳐 줄 단위 코멘트를 받고 싶을 때 |
| 5 | [jev-ultrafast](https://github.com/browser-use/jev-ultrafast) | 웹 화면 클릭·입력을 빠르고 싸게 대신해 줄 브라우저 에이전트가 필요할 때 |
| 6 | [openship](https://github.com/oblien/openship) | 내 서버에 앱을 빌드·배포해 주는 플랫폼이 필요할 때 |
| 7 | [tester-army-e2e](https://github.com/tester-army/e2e) | 말로 설명해서 웹·모바일 화면 테스트를 만들고 싶을 때 |
| 8 | [rea](https://github.com/morluto/rea) | 앱이나 실행 파일을 AI와 함께 분석(역공학)하고 싶을 때 |
| 9 | [system-design-notes](https://github.com/liquidslr/system-design-notes) | 시스템 설계 개념을 복습할 참고 자료 |
| 10 | [llm-wiki](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) | AI가 지식을 위키처럼 쌓아 가는 개인 지식베이스 아이디어 문서 |
| 11 | [herdr](https://github.com/herdrdev/herdr) | AI 에이전트를 터미널 창에서 오래 돌리고, 연결이 끊겨도 작업이 계속되게 하고 싶을 때 |
| 12 | [paperclip](https://github.com/paperclipai/paperclip) | 여러 AI 에이전트를 회사 조직처럼 역할·업무·예산으로 관리하고 싶을 때 |
| 13 | [rtk](https://github.com/rtk-ai/rtk) | **[토큰 절약: 명령 출력]** git·테스트·빌드 결과가 길 때. 출력을 60~90% 줄여 AI에 전달 |
| 14 | [headroom](https://github.com/headroomlabs-ai/headroom) | **[토큰 절약: 전체]** AI에 보내는 내용 전체를 내 컴퓨터에서 압축하고 싶을 때 |
| 15 | [serena](https://github.com/oraios/serena) | **[토큰 절약: 코드 읽기]** 큰 코드에서 파일 전체 대신 필요한 함수만 찾아 읽고 고치게 하고 싶을 때 |
| 16 | [magnitude](https://github.com/magnitudedev/magnitude) | 가진 Mac·PC에서 큰 오픈 모델을 GPU·RAM·SSD에 나눠 돌리고, 지금 쓰는 에이전트에 붙이고 싶을 때. 설치 파일은 수동 |
| 17 | [basalt](https://github.com/jesdga95/basalt) | NVIDIA Blackwell에서 Qwen4 같은 MoE를 돌리고, VRAM 밖 전문가는 RAM에 두고 싶을 때 |
| 18 | [strata](https://github.com/Niko1221/Strata) | 계정 없이 데스크톱·터미널에서 로컬 모델로 대화·코딩·이미지를 하고 싶을 때 |
| 19 | [omlx](https://github.com/jundot/omlx) | Apple Silicon Mac 메뉴 막대에서 로컬 모델을 켜 두고 코딩 도구에 붙이고 싶을 때 |
| 20 | [infisical](https://github.com/Infisical/infisical) | 시크릿을 한곳에서 다루고, 에이전트에는 진짜 키 대신 프록시가 자격 증명을 붙이게 하고 싶을 때 |
| 21 | [unsloth](https://github.com/unslothai/unsloth) | 오픈 모델을 로컬에서 돌리고 파인튜닝하고 싶을 때. UI 스킬 unslop과 다른 프로젝트 |
| 22 | [awesome-design-md](https://github.com/VoltAgent/awesome-design-md) | 알려진 사이트의 색·글꼴·간격을 DESIGN.md로 읽어 화면을 맞추고 싶을 때. 사이트 파일은 재배포 금지 |
| 23 | [argus](https://github.com/Ray-lea/Argus) | Windows PC가 느려진 원인을 30일 기록에서 찾고 싶을 때. Windows 전용 |
| 24 | [hermes-agent](https://github.com/NousResearch/hermes-agent) | 끝낸 작업을 스킬로 저장해 다시 쓰는 개인 AI 비서를 메신저·CLI에서 쓰고 싶을 때 |
| 25 | [claude-code-best-practice](https://github.com/shanraisshan/claude-code-best-practice) | Claude Code의 서브에이전트·명령·스킬·훅·MCP 쓰는 법을 찾아볼 참고 자료. 설치 없음 |
| 26 | [openai-plugins](https://github.com/openai/plugins) | Codex에 Figma·Notion 같은 서비스나 iOS·macOS 개발 플러그인을 붙이고 싶을 때. Codex 전용 |
| 27 | [langbot](https://github.com/langbot-app/LangBot) | Slack·Discord·Telegram 채팅방에 AI 봇을 넣고 싶을 때. 웹 관리 화면이 있는 서버 |
| 28 | [playwright](https://github.com/microsoft/playwright-mcp) | 에이전트가 브라우저를 열어 웹을 조사하고 테스트하게 하고 싶을 때. MCP 서버 |
| 29 | [security-guidance](https://github.com/anthropics/claude-plugins-official/tree/main/plugins/security-guidance) | Claude가 쓴 코드를 편집·커밋 때마다 자동으로 보안 검토하고 싶을 때. Claude Code 전용 |
| 30 | [discord](https://github.com/anthropics/claude-plugins-official/tree/main/external_plugins/discord) | 스마트폰 Discord로 집 컴퓨터의 Claude Code에 일을 시키고 싶을 때. Claude Code 전용 |

## 더 알아보기

| 파일 | 내용 |
|------|------|
| [AGENTS.md](AGENTS.md) | 설치 규칙과 AI가 따르는 설치 절차 전체 |
| [manifest-by-purpose.md](manifest-by-purpose.md) | 용도별로 묶은 스킬·도구 안내 (고를 때 먼저 보기 좋음) |
| [manifest-setup.md](manifest-setup.md) | 설치 선택 파일의 샘플 |
| [manifest-skill-origin.md](manifest-skill-origin.md) | 스킬별 상세 설명과 설치 방법 |
| [manifest-tool-origin.md](manifest-tool-origin.md) | 도구별 상세 설명과 설치 방법 |
| [skill-name-conflicts.md](skill-name-conflicts.md) | 이름이 같은 스킬이 있을 때 어느 쪽을 쓸지 정한 기록 |
| [skill-excludes.md](skill-excludes.md) | 설치하지 않을 스킬 목록 (ECC 99개) |

`works/`(받은 원본)와 `reports/`(설치 기록)는 git에 올라가지 않습니다.

## 라이선스

이 저장소는 [MIT 라이선스](LICENSE)입니다. 목록의 각 스킬과 도구는 각 저장소의 라이선스를 따릅니다.
