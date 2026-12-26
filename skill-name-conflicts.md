# Skill Name Conflicts

여러 저장소가 같은 이름의 스킬을 제공할 때, 툴 디렉토리(`~/.agents/skills`, `~/.gemini/antigravity/skills`, `~/.cursor/skills`, 지역은 `<프로젝트>/.agents/skills`)에 어느 쪽을 링크할지 정한 기록이다. 설치 원칙과 링크 규칙은 [AGENTS.md](AGENTS.md)를 따른다.

- **Claude에서는 충돌이 없다.** 플러그인 스킬은 `<플러그인>:<스킬>`(예: `pstack:tdd`) 이름으로 따로 로드되므로 모두 쓸 수 있다.
- **다른 툴은 이름당 하나만 쓴다.** 아래 표의 "링크된 쪽"(굵게)을 `install.sh`가 읽어(`lib/common.sh`의 `conflict_winner`), 설치 순서와 관계없이 그 저장소의 링크로 맞춘다. 나머지는 `CONFLICT`로 건너뛴다.
- **표에 없는 이름은 먼저 링크된 쪽이 남는다.** 설치 순서에 따라 결과가 바뀌므로, 새 `CONFLICT`가 나오면 사용자에게 고르게 하고 이 표에 추가한다(AGENTS.md 설치 요청 처리 절차의 멈춤 조건).

## 현재 결정 (2026-12-26 갱신)

| 스킬 이름 | 같은 이름을 가진 저장소 | 링크된 쪽 (결정) | 건너뛴 쪽 |
|-----------|-------------------------|------------------|-----------|
| `accessibility` | ECC, agent-harness | **ECC** | agent-harness (2026-12-26 이전 결정 복원. 내용은 같지 않다: agent-harness 쪽이 `Design Token Check` 절을 더한 변형본이다. Claude에는 agent-harness 쪽이 `accessibility`로, ECC 쪽이 `ecc:accessibility`로 따로 로드됨) |
| `agent-security-hardening` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `angular-developer` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `architecture-decision-records` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `benchmark` | ECC, gstack | **gstack** | ECC (2026-10-25 [skill-excludes.md](skill-excludes.md)로 제외) |
| `change-impact` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `contract-first` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `e2e-testing` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `frontend-a11y` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `frontend-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `handoff` | mattpocock-skills, agentmemory | **agentmemory** | mattpocock-skills |
| `make-interfaces-feel-better` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `mcp-dependency-review` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `nextjs-turbopack` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `nuxt4-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `prototype` | mattpocock-skills, emilkowalski-skills | **emilkowalski-skills** | mattpocock-skills |
| `react-native-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `react-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `react-performance` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `react-testing` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `recall` | pstack, agentmemory | **agentmemory** | pstack |
| `retro` | mattpocock-skills, gstack | **mattpocock-skills** | gstack |
| `tdd` | mattpocock-skills, pstack | **mattpocock-skills** | pstack |
| `teach` | mattpocock-skills, pstack | **mattpocock-skills** | pstack |
| `unslop` | pstack, unslop | **pstack** | unslop (2026-12-18. Claude 플러그인은 `unslop:unslop`으로 따로 로드됨) |
| `vite-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |
| `vue-patterns` | ECC, agent-harness | **ECC** | agent-harness (SKILL.md가 ECC와 같음, 2026-12-26 결정) |

- 같은 범위(전역끼리, 같은 프로젝트의 지역끼리)에 둘 다 설치했을 때만 충돌한다. 예: pstack을 지역으로 설치하면 전역의 `recall`·`tdd`·`teach`와는 충돌하지 않는다.
- 미정: `design-system`(ECC, ui-ux-pro-max-skill). 둘 다 전역이면 먼저 링크된 쪽이 남는다. 둘 다 같은 범위에 설치할 때 정한다.

## 링크된 쪽을 바꾸는 방법

1. 위 표에서 해당 이름의 "링크된 쪽"과 "건너뛴 쪽"을 바꾼다.
2. `./install.sh --link-only`를 실행한다. 새 결정 쪽이 링크를 가져가고, `~/.openskill-install/install-links`의 소유자도 바뀐다.
3. 확인: `Broken links: 0`이고, 이전 저장소 쪽이 `CONFLICT`로 나오며, `readlink ~/.agents/skills/<이름>`이 새 저장소의 원본(`<저장소>/works/<repo>/...` 또는 `~/.claude/skills/<이름>`)을 가리켜야 한다.
