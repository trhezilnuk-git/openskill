# Manifest by Purpose

[manifest-skill-origin.md](manifest-skill-origin.md)(스킬 #1~52)와 [manifest-tool-origin.md](manifest-tool-origin.md)(도구 #1~30)의 82개 저장소를 **용도별로** 다시 묶은 안내 문서다. 무엇을 설치할지 고를 때 먼저 이 문서로 범위를 좁히고, 자세한 설명·주의·설치 명령은 원본 항목을 본다. 실제 선택은 [manifest-setup.md](manifest-setup.md)를 복사한 `manifest-setup.local.md`에서 한다.

- **구분**: `스킬 #N` = manifest-skill-origin.md의 N번, `도구 #N` = manifest-tool-origin.md의 N번.
- **설치 방식**: `플러그인` = `claude plugin install`, `skills CLI` = `npx skills add … -a claude-code --copy`, `수동` = 원본 문서의 설치 방법을 직접 실행.
- **install.sh**: `자동` = 스크립트가 공용 원본에 받아 고른 툴에 설치·링크, `전역만`/`지역만` = 해당 범위만 지원, `보류` = 선택해도 건너뜀, `수동` = 도구라 경고만 출력.
- 이 문서는 요약이다. 원본 내용이 바뀌거나 항목이 추가되면 이 문서도 함께 고친다.

## 한눈에 보기

| 용도 | 항목 | 이런 때 고른다 |
|------|------|----------------|
| [1. 개발 방법론·워크플로](#1-개발-방법론워크플로) | superpowers, ECC, mattpocock-skills, pstack, gstack, spec-kit, rust-anything, pctf-prompt | 기획→계획→TDD→리뷰 같은 개발 절차를 에이전트에 일관되게 적용하고 싶을 때 |
| [2. 코딩 지침](#2-코딩-지침) | andrej-karpathy-skills, modern-web-guidance | 잘못된 가정, 과한 복잡도, 필요 이상의 코드, 옛 웹 패턴 같은 LLM 코딩 실수를 줄이고 싶을 때 |
| [3. 코드 이해·분석](#3-코드-이해분석) | Understand-Anything, graphify, serena, rea | 낯선 코드베이스나 바이너리를 파악하거나, 파일 전체 대신 심볼 단위로 찾고 고치게 하고 싶을 때 |
| [4. 메모리·지식 축적](#4-메모리지식-축적) | claude-mem, agentmemory, Continuous-Claude-v3, llm-wiki, onyx, last30days-skill | 세션이 바뀌어도 이전 작업 맥락을 이어 가거나, 사내 지식 베이스를 검색하거나, 최신 30일 여론을 모으고 싶을 때 |
| [5. 토큰·컨텍스트 절감](#5-토큰컨텍스트-절감) | 쓰는 양: ponytail, caveman · 읽는 양: rtk, headroom, context-mode · 보류: billion-context | 답변·코드 출력이나 명령·도구 출력 입력의 토큰을 줄이거나, 대화가 압축돼도 작업을 이어 가고 싶을 때 |
| [6. 다이어그램·시각화](#6-다이어그램시각화) | diagram-design, archify | 아키텍처·흐름·시퀀스를 HTML 도식으로 그리고 싶을 때 |
| [7. UI·프론트엔드 디자인](#7-ui프론트엔드-디자인) | ui-ux-pro-max-skill, frontend-design, taste-skill, hallmark, astryx, 21st-dev, hairline, unslop, impeccable, web-design-guidelines, emilkowalski-skills, univer, openui, awesome-design-md | 화면의 스타일 출발점, 부품, 생성형 UI, 사이트별 DESIGN.md, 선 그림, 표·문서 편집기, 레이아웃, 시각 완성도, 접근성, 모션을 AI가 뻔하지 않게 다루게 하고 싶을 때 |
| [8. 직무별 업무](#8-직무별-업무) | knowledge-work-plugins, claude-trading-skills | 영업·법무·재무·마케팅이나 개인 투자 점검 같은 비개발 업무를 에이전트로 할 때 |
| [9. 코드 리뷰](#9-코드-리뷰) | pr-agent, open-code-review, security-guidance | PR이나 변경 코드를 자동으로 리뷰하고 싶을 때 |
| [10. 테스트·브라우저 자동화](#10-테스트브라우저-자동화) | tester-army-e2e, jev-ultrafast, chrome-devtools-mcp, playwright | E2E 테스트, 웹 화면 조작, 라이브 Chrome 디버깅을 에이전트에 맡길 때 |
| [11. 배포](#11-배포) | openship | 셀프 호스트로 빌드·배포·TLS까지 처리하고 싶을 때 |
| [12. 에이전트 실행 환경](#12-에이전트-실행-환경) | discord, herdr, paperclip, claude-kit, ag-ui, plannotator, openworker, orca, agent-harness, magnitude, basalt, strata, omlx, infisical, unsloth, hermes-agent, langbot | 에이전트를 터미널 pane·작업 트리에서 돌리거나, 로컬 모델 엔진에 붙이거나, 시크릿을 프록시로 붙이거나, 계획에 메모를 달아 되돌리고 싶을 때 |
| [13. 스킬·플러그인 배포 인프라](#13-스킬플러그인-배포-인프라) | claude-plugins-official, vercel-labs-skills, find-skills, claude-code-setup, skill-creator, openai-plugins | 다른 항목을 설치하는 통로, 필요한 스킬을 찾아 주는 스킬, 코드베이스에 맞는 Claude Code 자동화를 추천받는 스킬 |
| [14. 학습 자료](#14-학습-자료) | system-design-notes, claude-code-best-practice | 시스템 설계 개념을 복습하거나 Claude Code 기능별 사용법을 찾아볼 때 |
| [15. 글쓰기·문서 품질](#15-글쓰기문서-품질) | asd-ste100-skill, pptx | 다른 에이전트가 읽는 영어를 모호하지 않게 다시 쓰거나, `.pptx`·`.potx`를 만들고 읽고 고치고 싶을 때 |
| [16. 모니터링·상황판](#16-모니터링상황판) | argus | PC가 느려진 원인을 기록에서 찾고 싶을 때 |
| [17. 영상 제작·편집](#17-영상-제작편집) | remotion-skills, ffmpeg-skill | 말로 설명해 영상을 새로 만들거나, 찍어 둔 영상을 내 컴퓨터에서 자르고 자막을 넣고 싶을 때 |

## 1. 개발 방법론·워크플로

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| superpowers | 스킬 #4 | 브레인스토밍, 계획, TDD, 디버깅, 코드 리뷰를 조합 가능한 스킬로 묶어 개발 절차를 강제한다 | 플러그인 | 자동 |
| ECC | 스킬 #5 | 스킬 280여 개, 에이전트, 언어별 rules, hooks를 한 번에 제공한다. `prompt-optimizer`(초안 프롬프트를 ECC 구성요소에 맞춰 고쳐 줌), `search-first`(코드 작성 전에 기존 패키지·MCP·스킬·GitHub를 먼저 찾음) 포함 | 플러그인 + rules 복사 | 자동 |
| mattpocock-skills | 스킬 #10 | 큰 프레임워크 대신 설계·구현·검증을 작은 스킬 단위로 제공한다(grilling, tdd, code-review 등) | 플러그인 | 자동 |
| pstack | 스킬 #22 | Cursor 공식 플러그인. `/pstack:poteto-mode`가 23개 플레이북(조사·버그·성능·리팩터링·밤샘 머지 등) 중 하나를 골라 스킬 55개를 대신 실행한다. arena·swarm 같은 병렬 워크플로와 원칙 스킬 포함 | 플러그인 | 자동 |
| gstack | 스킬 #2 | CEO·디자이너·엔지니어링 매니저·QA 같은 역할별 슬래시 스킬로 기획부터 배포까지 이어 간다 | clone + `./setup` | 전역만 |
| spec-kit | 스킬 #3 | 구현 전에 스펙을 정의하는 SDD 절차(`speckit-*` 스킬)를 프로젝트에 만든다 | `specify init` | 지역만 |
| rust-anything | 스킬 #50 | 앱을 한 조각씩 Rust로 옮기고 단계마다 원본과 결과를 비교한다. 옮길 가치가 있는지 먼저 잰다 | 플러그인(MCP 포함). CLI는 수동 | 자동 (CLI·Claude 외 MCP는 수동) |
| pctf-prompt | 스킬 #51 | 요청을 단순·계획 작업으로 나눠, 계획 작업은 PCTF(역할·맥락·작업·형식)로 재구성하고 12단계 중 필요한 것만 골라 계획 파일·산출물·완료 리포트까지 자율로 진행한다. 프롬프트 작성·개선에도 쓴다 | skills 폴더 링크 | 자동 |

- pctf-prompt는 설명이 "가장 먼저 적용한다"여서 모든 작업 요청에 먼저 걸린다. 코드·문서를 만드는 계획 작업에서는 새 GitHub 저장소 생성과 푸시를 절차로 적고 있어(원본 #51의 주의), 푸시를 원치 않는 프로젝트에는 전역보다 지역이 맞다.
- superpowers와 ECC는 TDD·리뷰·디버깅 스킬이 겹친다. 둘 다 설치하면 비슷한 스킬이 두 벌이 된다.
- 가볍게 시작하려면 mattpocock-skills, 강한 절차를 원하면 superpowers, 언어별 규칙까지 원하면 ECC가 맞다.
- pstack은 대부분 스킬이 자동 호출되지 않아 `/pstack:poteto-mode`로 직접 시작한다. 서브에이전트를 여러 개 병렬로 돌리는 작업에 강하고 그만큼 토큰을 많이 쓴다. `tdd`·`teach`·`recall`이 다른 항목과 이름이 겹친다.

## 2. 코딩 지침

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| andrej-karpathy-skills | 스킬 #1 | Karpathy가 지적한 LLM 코딩 함정을 줄이는 지침을 스킬로 제공한다. Cursor용 `.mdc` 룰 포함 | 플러그인 (+ 지역은 Cursor 룰 링크) | 자동 |
| modern-web-guidance | 스킬 #37 | HTML·CSS·클라이언트 JS를 짜기 전에 Chrome·Edge·Firefox·MDN이 관리하는 최신 웹 안내를 `search`/`retrieve`로 읽게 한다. 옛 패턴과 무거운 폴리필을 피한다 | 플러그인 | 자동 |

## 3. 코드 이해·분석

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| Understand-Anything | 스킬 #6 | 코드를 지식 그래프로 만들어 대시보드에서 탐색하고 질문한다 | 플러그인 | 자동 |
| graphify | 스킬 #27 | 코드·문서·SQL·PDF를 지식 그래프로 만들어 `graphify query`·`path`·`explain`으로 묻는다. 로컬 AST 파싱이라 코드 분석에 LLM을 쓰지 않는다. 지역 설치는 PreToolUse 훅을 넣는다 | CLI(`uv`) + `graphify install` | 자동 |
| serena | 도구 #15 | 언어 서버(LSP, 40여 개 언어) 기반 MCP 도구로 심볼 찾기·참조 찾기·파일 개요·이름 바꾸기·심볼 본문 교체를 한다. 파일 전체를 읽지 않아 읽는 토큰도 준다 | `uv` + `serena setup claude-code`(MCP) | 수동 |
| rea | 도구 #8 | Ghidra·IDA 같은 디컴파일러와 에이전트를 MCP로 연결해 앱·바이너리를 역공학한다 | 수동 | 수동 |

- Understand-Anything은 멀티에이전트로 분석해 대시보드에서 탐색하고, graphify는 로컬 AST로 결정적인 그래프를 만들어 CLI로 질의한다. 둘 다 "코드 지식 그래프"라 하나만 고른다.
- serena는 미리 만든 그래프가 아니라 언어 서버로 실시간 조회·편집하므로 위 둘과 함께 써도 역할이 겹치지 않는다. headroom의 `headroom wrap`이 serena를 기본으로 설치·등록한다.

## 4. 메모리·지식 축적

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| claude-mem | 스킬 #8 | 세션 작업을 훅으로 기록·압축해 다음 세션에 관련 맥락을 다시 넣어 준다 | 플러그인 | 자동 |
| agentmemory | 스킬 #7 | 로컬 메모리 서버로 세션을 기록하고 MCP/REST로 조회한다. 키 없이 BM25 검색 가능 | skills CLI + 서버 수동 실행 | 전역만 (서버는 수동) |
| Continuous-Claude-v3 | 스킬 #25 | 훅이 ledger·handoff로 세션 상태를 이어 가고, 스킬 활성화·편집 후 검증 훅·PostgreSQL 기억 저장을 제공한다(에이전트 32, 스킬 109, 훅 30) | 대화형 마법사 + Docker | 보류 |
| onyx | 스킬 #29 | 사내 문서·지식 베이스(Confluence, Slack, Google Drive 등)를 onyx-cli로 검색·질의한다. 문서 랭킹/인용 JSON 반환 또는 LLM 합성 답변 생성 | skills 복사(clone + 링크) | 자동 |
| last30days-skill | 스킬 #30 | Reddit, X, YouTube, HN, Polymarket 등 10개 이상 출처에서 최근 30일간의 여론·반응을 수집·채점해 브리핑한다 | 플러그인 | 자동 |
| llm-wiki | 도구 #10 | 에이전트가 지식을 위키로 누적·유지하게 하는 아이디어 문서(설치물 없음) | 수동 | 수동 |

- claude-mem과 agentmemory는 둘 다 세션 기록 훅을 쓰고 `handoff` 같은 같은 이름의 스킬이 있다. 다른 툴에는 먼저 설치된 쪽만 링크된다.
- onyx는 사내 연결 데이터소스를 검색·질의하는 엔터프라이즈 RAG 스킬이다. CLI(onyx-cli) 사전 설치와 Onyx 서버/PAT 설정이 필요하다.
- context-mode(5번)도 대화 압축 전후로 작업 상태를 저장·복원한다. 세션 복원 기능을 여러 개 켜면 같은 일을 하는 훅이 겹친다.
- Continuous-Claude-v3는 설치·제거 때 `~/.claude` 전체를 백업·교체하므로 스크립트가 설치하지 않는다. 쓰려면 claude-mem·agentmemory와 역할이 겹치는지 먼저 정한다.

## 5. 토큰·컨텍스트 절감

토큰은 **쓰는 양**(모델이 내보내는 답변·코드, 출력 토큰은 입력보다 비싸다)과 **읽는 양**(모델이 받는 명령 출력·도구 결과·파일·대화 기록) 두 쪽에서 줄인다. 대부분 항상 켜지는 훅이나 프록시로 동작하므로 효과(절감량 명령)를 보면서 하나씩 더한다.

| 항목 | 구분 | 줄이는 쪽 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-----------|-------------|-----------|------------|
| ponytail | 스킬 #24 | 쓰는 양(코드) | 코드를 쓰기 전에 "필요한가 → 이미 있나 → 표준 라이브러리 → … → 최소 구현" 순서로 가장 작은 변경을 고른다. band로 작업 비용·토큰 표시 | 플러그인(훅 포함) | 자동 |
| caveman | 스킬 #11 | 쓰는 양(답변) | 답을 결론부터 짧게(README 예: 63 → 20토큰), 코드·명령·오류 메시지는 그대로. `/caveman-compress`로 `CLAUDE.md` 같은 메모리 파일도 줄인다 | 플러그인(훅 포함). 입력 압축 프록시는 CLI 수동 | 자동 (플러그인만) |
| rtk | 도구 #13 | 읽는 양(셸 출력) | Bash 명령을 `rtk` 버전으로 바꿔 git·테스트·빌드·`ls` 출력을 60~90% 줄인다. `rtk gain`으로 확인 | 바이너리 + `rtk init -g`(훅) | 수동 |
| headroom | 도구 #14 | 읽는 양(요청 전체) | 로컬 프록시가 도구 출력·로그·JSON·파일·기록을 유형별로 압축하고 원문은 로컬에 보관해 되찾게 한다. `headroom wrap claude`. 업로드 비콘은 `HEADROOM_BEACON=off`로 끈다 | `uv` + 프록시 실행 | 수동 |
| context-mode | 스킬 #28 | 읽는 양(도구 출력) | 코드를 샌드박스에서 돌려 결과만 넣고, 문서·URL은 색인해 필요한 부분만 검색한다. 압축 뒤 작업 상태 복원. 다른 툴은 MCP 서버를 직접 등록해야 스킬이 동작 | 플러그인(MCP + 훅). 다른 툴 MCP는 수동 | 자동 (Claude) |
| billion-context | 스킬 #15 | 읽는 양(대화 기록) | 컨텍스트를 압축해 약 100K 창으로 긴 단일 세션을 유지한다 | npm + `bili plugin install claude` | 보류 |

- **쓰는 양**: caveman은 답변 문장, ponytail은 코드 양을 줄인다. 둘 다 매 세션 자동으로 켜지는 훅이라 지시가 겹칠 수 있으니 하나로 시작한다.
- **읽는 양**: rtk(Bash 출력만, 가장 가벼움), context-mode(도구 출력을 MCP 샌드박스로), headroom(프록시로 요청 전체)가 같은 출력을 겹겹이 처리할 수 있다. 하나를 먼저 켜고 `rtk gain`, `/context-mode:ctx-stats`, `headroom savings`로 절감량을 본 뒤 더한다.
- serena(3번)도 파일 전체 대신 심볼만 읽게 해 읽는 양을 줄인다.
- caveman 프록시, billion-context는 설정·훅·프록시를 바꾸기 때문에 스크립트가 설치하지 않는다. 쓰려면 원본 문서의 설치 방법을 직접 실행한다.

## 6. 다이어그램·시각화

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| diagram-design | 스킬 #9 | 아키텍처·흐름·시퀀스 등 40여 종 도식을 그림자 없는 HTML+SVG 한 파일로 만든다. 사이트 브랜드에 맞춤 가능 | skills CLI | 자동 |
| archify | 스킬 #12 | 아이디어·계획·코드베이스를 탐색 가능한 인터랙티브 HTML 다이어그램으로 만든다 | skills CLI | 자동 |

- 정적인 설명용 도식은 diagram-design, 코드에서 근거를 찾아 탐색 가능한 도식은 archify가 맞다. 둘 다 숫자 차트·대시보드용은 아니다.

## 7. UI·프론트엔드 디자인

작업 순서대로 정리했다. 위에서 아래로 갈수록 "시작"에서 "다듬기·점검"으로 간다.

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| ui-ux-pro-max-skill | 스킬 #16 | 앱 성격·도메인에 맞는 스타일, 컬러 팔레트, 폰트 조합과 디자인 시스템을 제안한다(백지에서 시작할 때) | 플러그인 | 자동 |
| frontend-design | 스킬 #21 | Anthropic 공식 스킬. 주제·대상을 정하고 서체·타입 스케일·색을 의도적으로 골라 템플릿 같은 기본값을 피한다 | 플러그인 | 자동 |
| taste-skill | 스킬 #18 | 시각 방향 설정 → 참고 이미지 선별 → 브라우저 렌더링 확인으로 "감각 있게" 같은 모호한 요청을 절차로 바꾼다 | 플러그인 | 자동 |
| hallmark | 스킬 #19 | 테마 50개 중 3개를 보여 고른 재료로, 방문자가 할 일에 맞춰 페이지를 만든다. `/hallmark`, `redesign`, `audit`. Floor/Reflex/Finish 검사 | skills CLI | 자동 |
| astryx | 스킬 #32 | Meta의 React 19 디자인 시스템. 부품 150개 이상과 테마 7개를 CLI·MCP로 읽고 맞춘다. 플러그인 스킬은 시작 안내만 담는다 | 플러그인 | 자동 |
| 21st-dev | 스킬 #33 | 21st.dev의 React·shadcn 부품·테마·템플릿을 `find`/`show`/`create`/`check`로 찾아 쓴다. 검색은 무료, 코드·생성은 사용량을 센다 | 플러그인(MCP 포함) | 자동 |
| hairline | 스킬 #34 | 포인터에 반응하는 등각 선 그림 33개. `/hairline-create`로 새 그림, `/hairline-adopt`로 SVG를 새 그림으로 다시 짓는다. 플러그인이 아니다 | skills CLI | 자동 |
| unslop | 스킬 #35 | 완성 화면의 AI 티를 먼저 잡고, 간격→색→아이콘→문구→글꼴→배치→디테일→그림→움직임 9단계로 다시 만든다 | 플러그인 | 자동 |
| impeccable | 스킬 #20 | 타이포·여백·대비를 진단해 구체적인 수정 지시로 바꾼다. 명령 24개와 결정적 검사 규칙 61개 | 플러그인(훅 포함) | 자동 |
| web-design-guidelines | 스킬 #17 | 키보드 내비게이션, 폼 상태, 포커스 링 등 사용성·접근성을 Vercel 가이드라인으로 검사한다 | skills CLI | 자동 |
| emilkowalski-skills | 스킬 #13 | easing, 애니메이션, 테두리·그림자처럼 에이전트가 자주 틀리는 UI 결정을 같은 기준으로 맞춘다 | skills CLI | 자동 |
| univer | 스킬 #36 | Univer Office SDK로 표·문서 편집기를 넣을 때 Web/Server/AI/Binding SDK를 가른다. 엔진의 표·문서 편집과 수식은 Apache-2.0이고, 실시간 협업·오피스 파일 입출력은 별도 라이선스다 | skills CLI | 자동 |
| openui | 스킬 #42 | 모델 답을 텍스트가 아니라 OpenUI Lang 스트림으로 만들어 React·Vue·Svelte·Angular·SwiftUI·Jetpack Compose와 채팅 카드로 그린다. 링크는 엔진이 아니라 `thesysdev/skills`의 `skills/openui` | skills CLI | 자동 |
| awesome-design-md | 도구 #22 | 알려진 사이트의 시각 언어를 DESIGN.md로 읽어 새 화면을 그 톤에 맞춘다. 사이트 파일은 재배포가 금지라 사용자가 MIT로 확인한 파일만 자기 프로젝트에 둔다 | 수동 | 수동 |

- 서비스 안에 엑셀·워드 같은 편집기를 넣을 때는 univer. 엔진 저장소 `dream-num/univer`가 아니라 스킬 저장소 `dream-num/skills`의 `build-with-univer`를 링크한다.
- 새 화면을 만들 때는 frontend-design·taste-skill·hallmark 중 하나를 고른다. 셋 다 "뻔한 AI 디자인 피하기"가 목표라 함께 설치하면 지시가 겹친다. React 19 디자인 시스템 부품이 필요하면 astryx, 기존 React·shadcn 예제를 찾아 쓸 때는 21st-dev를 더한다. 포인터에 반응하는 선 그림만 필요하면 hairline.
- 이미 만든 화면은 unslop(AI 티를 9단계로 다시 만듦), impeccable(시각 완성도), web-design-guidelines(사용성·접근성)로 점검한다. unslop과 hallmark의 검사 목표가 겹친다. impeccable은 Edit/Write 때마다 훅이 돈다.
- `unslop` 이름은 pstack에도 있다. 다른 툴에는 pstack 쪽만 링크된다.
- ui-ux-pro-max-skill의 `design-system`은 ECC에도 같은 이름이 있다.

## 8. 직무별 업무

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| knowledge-work-plugins | 스킬 #14 | 영업·고객지원·법무·재무·마케팅 등 11개 직무별 플러그인(스킬·커넥터·명령·서브에이전트) | 플러그인(직무별 선택) | 보류 |
| claude-trading-skills | 스킬 #48 | 개인 투자자용 시장 점검·종목 검색·백테스트·매매 일지 스킬 80여 개. 투자 자문이 아니다 | 플러그인 4개 | 자동 (API 키는 수동) |

- 설치할 직무 플러그인을 먼저 골라야 해서 스크립트가 건너뛴다.

## 9. 코드 리뷰

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| pr-agent | 도구 #3 | PR 댓글 명령(`/describe`, `/review`, `/improve`, `/ask`)으로 PR을 자동 리뷰한다. GitHub·GitLab 등 지원 | 수동 | 수동 |
| open-code-review | 도구 #4 | 알리바바 규모에서 검증된 결정적 검사(NPE·XSS·SQL 인젝션 등)와 LLM 리뷰를 합쳐 줄 단위 코멘트를 남긴다. 사용 연한은 저장소 소개에서 확인하지 못했다 | 수동 | 수동 |
| security-guidance | 도구 #29 | Claude가 쓴 코드를 편집·턴 종료·커밋 때 자동으로 보안 검토한다. 훅 전용, Claude Code 전용 | 플러그인 | 수동 |

- 개발 중 에이전트 안에서 리뷰하는 것은 1번(superpowers·ECC·mattpocock의 리뷰 스킬)이고, 이 둘은 PR·저장소 단위로 따로 돌리는 리뷰 도구다.

## 10. 테스트·브라우저 자동화

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| tester-army-e2e | 도구 #7 | 자연어로 웹·모바일 E2E 테스트를 수행하고, 성공한 동작은 모델 호출 없이 재생한다 | 수동 | 수동 |
| jev-ultrafast | 도구 #5 | 작은 모델로 클릭·입력·스크롤을 골라 웹 작업을 빠르고 저렴하게 자동화한다 | 수동 | 수동 |
| chrome-devtools-mcp | 스킬 #40 | 라이브 Chrome에서 성능 추적, 네트워크·콘솔 디버깅, 페이지 자동화를 한다. 스킬이 MCP·CLI 사용법을 가르친다. Claude 외 MCP 등록은 수동 | 플러그인 | 자동 (MCP 등록은 Claude 플러그인만) |
| playwright | 도구 #28 | Microsoft의 브라우저 자동화 MCP 서버. 웹 조사, 양식 입력, 화면 캡처, 흐름 테스트를 한다 | 플러그인(MCP만) | 수동 |

## 11. 배포

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| openship | 도구 #6 | 저장소를 지정하면 빌드·배포·라우팅·TLS까지 처리하는 셀프 호스트 배포 플랫폼 | 수동 | 수동 |

## 12. 에이전트 실행 환경

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| herdr | 도구 #11 | 코딩 에이전트용 터미널 멀티플렉서. 연결이 끊겨도 에이전트가 계속 돌고, agent skill로 에이전트가 pane을 조회·제어한다 | 수동(바이너리 + skills CLI) | 수동 |
| discord | 도구 #30 | 스마트폰의 Discord로 실행 중인 Claude Code 세션에 일을 시키고 답을 받는다. Claude Code 전용 | 플러그인 + 봇 토큰 | 수동 |
| claude-kit | 스킬 #31 | `savvy-flow`: 세션 모델이 계획·리뷰하고 티어별 워커 서브에이전트 5종이 구현한다. `savvy-progress`: 프롬프트 위 진행 바와 서브에이전트 패널(`/agents-info`)을 보여 주는 Claude Code mod | 플러그인 (Claude용) | 자동 |
| paperclip | 도구 #12 | 여러 AI 에이전트를 조직도·역할·티켓으로 묶어 작업 배정, 정기 작업, 비용·예산을 관리하는 셀프 호스트 서버 앱(웹 UI) | 수동(`npx paperclipai onboard`) | 수동 |
| ag-ui | 스킬 #38 | 에이전트와 앱 사이의 양방향 이벤트 규격. 같은 에이전트가 웹·모바일·터미널·Slack을 돌릴 수 있다. 설치되는 스킬은 .NET SDK용 `ag-ui-dotnet`이다 | 플러그인 | 자동 |
| plannotator | 스킬 #39 | 계획·스펙·HTML·diff에 브라우저에서 메모를 달아 에이전트에 되돌린다. 바이너리와 훅은 수동이고, 이 저장소는 코어 스킬을 링크하고 Claude 플러그인을 설치한다 | 플러그인 + skills 링크. 바이너리는 수동 | 자동 (바이너리·훅은 수동) |
| openworker | 스킬 #43 | 데스크톱·웹 앱·Node 스크립트에 OpenWorker 하네스 SDK(도구, 승인, 스트리밍, 패키징)를 넣는다. 링크는 `openworker-harness-builder`만. 데스크톱 앱은 수동 | skills CLI | 자동 (앱은 수동) |
| orca | 스킬 #44 | Claude Code·Codex를 작업 트리·채팅·터미널·슬랙에서 같이 돌리고, 원격 머신에서 이어 간다. `skills/*` 중 SKILL.md 11개를 링크한다. 앱은 수동 | skills CLI | 자동 (앱은 수동) |
| agent-harness | 스킬 #52 | Head 에이전트가 역할 에이전트 10종(기획·설계·개발·검증·보안 등)을 herdr·Orca 터미널에 띄워 지시·대기·교차 검증·해제하고, 팀원별 현황판도 연다. 스킬 폴더 23개를 링크하고 팀을 띄우기 전에 선수조건(caveman, karpathy-guidelines, superpowers, gstack)을 점검한다. 비공개 저장소라 clone 권한이 필요하다 | skills 폴더 링크 | 자동 |
| magnitude | 도구 #16 | 큰 오픈 모델을 GPU·RAM·SSD에 나눠 돌리고 Pi·OpenCode·Hermes·Codex에 붙인다. 설치 파일은 수동 | 수동 | 수동 |
| basalt | 도구 #17 | NVIDIA Blackwell에서 Qwen4 같은 MoE를 돌리고, VRAM 밖 전문가는 RAM에 둔다. README는 Strata에서 갈라졌다고 적는다 | 수동 | 수동 |
| strata | 도구 #18 | 계정 없이 데스크톱·터미널에서 로컬 모델로 대화·코딩·이미지를 한다. README는 모든 팩이 6 GiB GPU 또는 16 GiB Mac에서 시작한다고 적는다 | 수동 | 수동 |
| omlx | 도구 #19 | Apple Silicon Mac 메뉴 막대에서 로컬 모델을 켜 두고 OpenAI 호환 클라이언트에 붙인다. 연속 배치와 RAM·SSD KV 캐시 | 수동 | 수동 |
| infisical | 도구 #20 | 시크릿·인증서·권한 접근을 한곳에서 다루고, Agent Vault 프록시가 네트워크 경계에서 자격 증명을 붙인다. 기여자용 `.agents/skills`는 링크하지 않는다 | 수동 | 수동 |
| unsloth | 도구 #21 | 오픈 모델을 로컬에서 돌리고 파인튜닝한다. 학습·실행용이며 스킬 #35 unslop과 다른 프로젝트다. 용도 17개 안에 학습 전용 칸이 없어 여기 둔다 | 수동 | 수동 |
| hermes-agent | 도구 #24 | 대화를 기억하고 끝낸 작업을 스킬로 저장해 다시 쓰는 개인 비서. 메신저·CLI에서 쓰고 예약 작업을 돌린다. 자체 스킬은 다른 툴에 링크하지 않는다 | 수동 | 수동 |
| langbot | 도구 #27 | Slack·Discord·Telegram 등 채팅방에 AI 봇을 넣는 서버. 웹 관리 화면에서 워크플로·지식 베이스·모델을 설정한다 | 수동(Docker 또는 클라우드) | 수동 |

## 13. 스킬·플러그인 배포 인프라

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| claude-plugins-official | 도구 #1 | Anthropic이 관리하는 공식 Claude Code 플러그인 마켓플레이스 | 스크립트가 필요할 때 자동 등록 | 수동 |
| vercel-labs-skills | 도구 #2 | 여러 에이전트에 같은 명령으로 스킬을 설치하는 `npx skills` CLI. 이 저장소의 링크 경로 근거 | 설치 없이 `npx`로 사용 | 수동 |
| find-skills | 스킬 #23 | "X용 스킬 있어?" 같은 질문에 skills.sh와 `npx skills find`로 스킬을 찾아 설치 수·출처·스타로 검증해 추천한다 | skills CLI | 자동 |
| claude-code-setup | 스킬 #41 | 코드베이스를 읽고 Claude Code용 훅·스킬·MCP·서브에이전트를 카테고리당 1–2개 추천한다. 파일을 수정하지 않는다 | 플러그인 | 자동 |
| skill-creator | 스킬 #47 | 스킬을 만들고 고치고, 평가를 돌려 성능과 호출 정확도를 잰다 | 플러그인 | 자동 |
| openai-plugins | 도구 #26 | OpenAI가 관리하는 Codex 플러그인 예시 모음이자 마켓플레이스. Figma·Notion·iOS/macOS 개발 등 65개. Codex 전용 | 수동(`codex plugin add`) | 수동 |

- 직접 고를 필요는 거의 없다. superpowers·mattpocock-skills는 claude-plugins-official을, diagram-design·archify·emilkowalski-skills·agentmemory는 vercel-labs-skills를 거쳐 설치된다.
- find-skills가 찾은 스킬은 바로 설치하지 말고 AGENTS.md의 "저장소 추가 절차"로 등록한다. 스킬이 제안하는 `npx skills add … -g -y`는 이 저장소의 공용 원본 원칙을 거치지 않는다.
- claude-code-setup은 공식 마켓플레이스의 플러그인이고, 링크되는 스킬 이름은 `claude-automation-recommender`다. 추천만 하고 파일을 고치지 않는다.

## 14. 학습 자료

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| system-design-notes | 도구 #9 | 『System Design Interview』 챕터별 요약 노트(스케일링, 레이트 리미터, 일관 해싱 등) | 수동 | 수동 |
| claude-code-best-practice | 도구 #25 | Claude Code의 서브에이전트·명령·스킬·훅·MCP를 기능별로 정리한 참고 저장소. 공식 문서가 아니다 | 설치 없음 | 수동 |

## 15. 글쓰기·문서 품질

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| asd-ste100-skill | 스킬 #26 | 항공 정비 매뉴얼용 간이 기술 영어(ASD-STE100) 규칙으로 툴 설명·오류 메시지·에이전트 지시를 한 단어 한 뜻, 한 문장 한 지시로 다시 쓴다. 구조 검사 linter 포함 | skills CLI | 자동 |
| pptx | 스킬 #45 | `.pptx`·`.potx`를 만들거나 읽고 고친다. 새 파일은 `pptxgenjs`, 있는 파일은 XML을 풀어 고친다. Claude 문서 기능의 참고 구현 | skills 폴더 링크 | 자동 |

- 영어 전용이다. 사람이 읽을 README·PR 설명에는 느슨한 STE-flavored 모드를 쓴다.
- pptx의 README 설치 명령은 `document-skills` 플러그인이라 xlsx·docx·pdf도 함께 설치한다. 이 항목은 `skills/pptx`만 링크한다.

## 16. 모니터링·상황판

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| argus | 도구 #23 | Windows 작업 관리자 대체 앱. 30일 기록으로 PC가 느려진 원인 프로그램을 찾는다. Windows 전용 | 수동 | 수동 |

## 17. 영상 제작·편집

| 항목 | 구분 | 무엇을 하나 | 설치 방식 | install.sh |
|------|------|-------------|-----------|------------|
| remotion-skills | 스킬 #46 | React 코드로 영상을 새로 만드는 Remotion의 공식 스킬 14개. 자막·지도·렌더링 포함 | skills CLI | 자동 (Remotion은 프로젝트에 설치) |
| ffmpeg-skill | 스킬 #49 | 찍어 둔 영상을 내 컴퓨터의 FFmpeg로 자르고, 자막·세로 변환·음량을 맞춘다. 도구 41개 | npx 또는 링크 | 자동 (FFmpeg·MCP는 수동) |

- remotion-skills는 영상을 만들고, ffmpeg-skill은 있는 영상을 고친다. 서로 대신하지 않는다.
- Remotion은 직원 4명 이상인 영리 조직이면 회사 라이선스가 필요하다.
