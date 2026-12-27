# F02 목록 문서(카탈로그) — api_spec

## 1. 개요

- **목적**: 스킬·도구 목록 문서의 항목 형식, 번호·개수 규칙, 제외 목록과 이름 충돌 결정 문서의 형식을 정한다. 이 문서들은 읽는 코드가 정한 형식을 따라야 해서, 형식 자체가 다른 feature와의 계약이다.
- **근거 코드**: 코드는 없다. 형식을 읽는 곳은 `lib/repos.sh`의 `install_repo`(F05), `lib/common.sh`의 `skill_excluded`·`conflict_winner`(F06), `scripts/build-picker.py`(F03), `install.sh`의 `parse_setup`(F04)이다.
- **근거 파일**: `manifest-skill-origin.md`, `manifest-tool-origin.md`, `manifest-by-purpose.md`, `manifest-setup.md`, `skill-excludes.md`, `skill-name-conflicts.md`
- **규칙 원본**: [AGENTS.md](../../../AGENTS.md)의 "문서" 표와 "저장소 추가 절차"(항목을 더하는 순서). 이 문서는 규칙을 옮기지 않고 파일이 실제로 가진 형식과 읽는 쪽을 적는다.
- **목록**: [feature_set.md](../feature_set.md)의 F02 행
- **흐름**: [dataflow.md](dataflow.md)

## 2. 명령과 옵션

없음. F02는 실행 파일을 가지지 않는 문서 feature다. 항목을 더하고 고치는 절차는 [AGENTS.md](../../../AGENTS.md)의 "저장소 추가 절차"가 원본이며 흐름은 [dataflow.md](dataflow.md)에 있다.

## 3. 환경변수와 내부 변수

없음. 파일의 위치는 `REPO_ROOT`(각 스크립트가 자기 위치로 정함, [F06 api_spec](../link-management/api_spec.md) 3절)와 `ROOT`(`build-picker.py`가 `scripts/`의 상위 폴더로 정함, [F03 api_spec](../picker/api_spec.md))에서 정해진다.

## 4. 입력·출력 파일

사람(또는 "저장소 추가 절차"를 따르는 에이전트)이 쓰고, 아래 코드가 읽는다. 지금 값은 스킬 52, 도구 30, 합계 82이며 문서에 쓰기 전에 9절 명령으로 센다.

### 4.1 `manifest-skill-origin.md`, `manifest-tool-origin.md` (사람이 W)

- 항목 머리: `## N. <이름>`. `N`은 파일 안에서 1부터 이어지는 번호(스킬 #1~52, 도구 #1~30)이고, `<이름>`은 저장소 이름이다.
- 필드: 한 줄에 `- **<필드>**: <값>`. 아래 6개를 쓴다. 값이 다음 줄로 이어지면 두 칸 들여쓴다.

  | 필드 | 내용 |
  |------|------|
  | `저장소` | GitHub(또는 gist) 주소 |
  | `공식 설명` | 저장소 소개 문구 원문과 한국어 해석 |
  | `선택 이유` | 이럴 때 고른다 + 핵심 기능. 토큰 절감 항목은 `[토큰: 쓰는 양]` 또는 `[토큰: 읽는 양]`이 앞에 붙는다 |
  | `장점` | 설치했을 때의 이점. 라이선스 문구가 여기에 있으면 `license_of`가 읽는다 |
  | `주의` | 설치했을 때의 주의점 |
  | `설치 방법` | 저장소 README의 Claude용 방식과 범위(전역/지역) |

- 읽는 쪽: 사람. `install_repo`의 분기 이름이 이 파일의 `<이름>`과 같아야 한다(4.3절). `lib/repos.sh`의 머리 주석은 이 파일을 "Source of truth"라고 적고, 보류·도구 경고 문구가 이 파일 이름을 가리키지만(6절) 코드가 이 파일을 열어 읽지는 않는다.
- 도구 파일은 스킬 디렉토리에 링크하는 대상이 아니다. 같은 필드 구성이지만 `설치 방법`을 에이전트가 직접 실행한다.

### 4.2 `manifest-setup.md` (샘플. 사람이 W, 아래가 R)

두 원본 파일의 내용을 합치고 선택 줄을 붙인 샘플이다. 에이전트가 복사해 설정 파일을 만든다(F04). 구역은 `# ` 머리 줄로 나뉜다.

| 구역 | 내용 |
|------|------|
| 머리글과 표 | 설정 파일 두 개의 역할, 기존 설정 유지 절차. 항목이 아님 |
| `# AI 툴 선택` | `- [ ] Claude` `- [ ] Codex` `- [ ] Cline` `- [ ] Gemini` `- [ ] Antigravity` `- [ ] Cursor` 6줄. 형식 설명은 [F04 api_spec](../setup-config/api_spec.md) |
| `# 스킬` | `## 1.` ~ `## 52.` |
| `# 도구` | `## 1.` ~ `## 30.` |

항목 하나의 모양:

```text
## <N>. <이름>
- **저장소**: ...            (필드 6개. 4.1절과 같은 이름)
...
> <설명 줄>                   (선택. 수동 단계·범위 제한 안내)

**설치 선택**
- [x] 미설치
- [ ] 전역
- [ ] 지역
```

- 스킬 항목의 선택 줄은 `미설치` / `전역` / `지역`, 도구 항목은 `미설치` / `설치`. 기본값은 모두 `[x] 미설치`다.
- `> ` 줄은 `build-picker.py`의 `note_of`가 읽어 화면에 보여 준다.
- 읽는 곳과 읽는 부분:

  | 읽는 쪽 | 읽는 부분 | 방법 |
  |---------|-----------|------|
  | F03 `build-picker.py` | `# 스킬`·`# 도구` 아래 모든 항목과 필드 | `sections`(머리 `## N. 이름`), `fields_of`(`- **필드**: 값`), `note_of` |
  | F03 `build-picker.py` | 설정 파일에서 체크 | `checks_of`. 샘플 자체의 체크는 읽지 않고, 두 설정 파일의 체크만 읽는다 |
  | F04 `install.sh` | 설정 파일(샘플의 복사본)의 `## N. 이름`과 체크 줄, `# AI 툴` 구역 | `parse_setup`, `parse_ai_tools`. 형식은 [F04 api_spec](../setup-config/api_spec.md) |
  | `scripts/selection.py apply` | 샘플 전체 | 샘플에 체크를 반영해 설정 파일 생성. 에이전트가 `diff`로 확인 |

- 샘플이 바뀌면(항목 추가·설명 수정) 기존 설정 파일은 샘플의 "기존 설정 유지" 절차(항목 이름 기준으로 체크를 옮김)로 갱신한다. 절차 원본은 이 파일 머리글이다.

### 4.3 이름 규칙: `<이름>`이 만나는 곳

한 저장소의 `<이름>`은 아래 다섯 곳에서 글자 그대로 같아야 한다. 하나라도 다르면 6절의 실패가 난다.

| 곳 | 맞춰야 하는 이유 |
|----|------------------|
| `manifest-skill-origin.md` 또는 `manifest-tool-origin.md`의 `## N. <이름>` | 원본 |
| `manifest-setup.md`의 `## N. <이름>`(번호도 원본과 같게) | 샘플. `parse_setup`이 이름을 그대로 `install_repo`에 넘긴다 |
| `manifest-by-purpose.md`의 행 `\| <이름> \| 스킬 #N \|` 또는 `\| <이름> \| 도구 #N \|` | `purpose_of`가 이름으로 찾는다. 없으면 `build-picker.py`가 종료 1 |
| `lib/repos.sh`의 `install_repo` 분기 | 스킬은 `repo_<이름>`(또는 보류), 도구는 `repo_tool_unsupported` 목록에 이름이 있어야 한다. 없으면 `Unknown repo in setup file: <이름>` |
| `skill-excludes.md`의 `- <이름>/<스킬>` | 링크할 때 `link_sources`가 쓰는 저장소 이름과 같아야 제외가 맞는다 |

### 4.4 `manifest-by-purpose.md` (사람이 W, F03이 R)

- 구역: `## 한눈에 보기` 표(카테고리 17개), 이어서 카테고리마다 `## N. <제목>` 구역과 표.
- 읽는 행: 줄 시작이 `| <이름> | 스킬 #<N> |` 또는 `| <이름> | 도구 #<N> |`인 표 행. `<이름>`이 `항목`이면 머리 행이라 건너뛴다.
- 카테고리는 행 위쪽의 가장 가까운 `## <번호>. <제목>`이다. `purpose_of`는 이름 → (번호, 제목)을 만든다.
- 같은 이름이 여러 구역에 있으면 **나중 행**이 이긴다(딕셔너리를 덮어씀). 지금은 모든 항목이 한 카테고리에만 있어 표의 행 수와 항목 수가 같다(9절 명령으로 센다).
- 항목이 하나라도 이 파일에 없으면 `build-picker.py`가 `purpose에 없는 항목: <이름들>`을 stderr에 쓰고 종료 1이다(`picker.html`은 쓰지 않는다).

### 4.5 `skill-excludes.md` (사람이 W, F06이 R)

- 형식: 한 줄에 `- <저장소>/<스킬 이름>`. 이 형식과 줄 전체가 같은 줄만 읽는다(`grep -qxF`). 머리글과 `## 분류 (N)` 제목, 빈 줄은 읽지 않는다.
- 지금은 저장소 `ECC`의 스킬 99개를 분류 6개(Django 5, 기타 언어 21, 네트워크/홈랩 10, ML/벤치마크/리서치 13, 콘텐츠/마케팅/비즈니스 34, 산업 운영/의료/과학 16)로 나눠 적는다.
- 읽는 함수: `skill_excluded <repo> <name>`. 파일이 없으면 제외 없음. 결정은 사용자가 하며 에이전트가 임의로 더하거나 빼지 않는다([AGENTS.md](../../../AGENTS.md) "설치 원칙" 3번).
- 읽는 쪽 계약(`link_sources`가 `cursor-rule`은 보지 않음 등)은 [F06 api_spec](../link-management/api_spec.md) 4.3·5.3절이다.

### 4.6 `skill-name-conflicts.md` (사람이 W, F06이 R)

- 형식: 마크다운 표. `|`로 나눈 2열이 `` `<스킬 이름>` ``(백틱 포함, 공백 제거)이고, 4열이 굵은 글씨 `**<저장소>**`인 행이 결정이다. 3열과 5열 이후는 읽지 않는다.
- 읽는 함수: `conflict_winner <name>`. 2열이 일치하는 첫 행의 4열에서 공백과 `*`를 뺀 값을 출력한다. 없으면 빈 값. 파일이 없으면 빈 값.
- 효과: `link_one`이 같은 이름의 다른 저장소 링크를 이 승자 쪽으로 바꾼다. 표에 없는 이름은 먼저 링크된 쪽이 남고 `CONFLICT`가 난다. 바꾸는 법은 파일 아래 "링크된 쪽을 바꾸는 방법"이다.
- 지금 표는 결정 27행이다. 읽는 쪽 계약은 [F06 api_spec](../link-management/api_spec.md) 4.3절이 원본이고 이 문서는 파일 쪽 형식만 적는다.

## 5. 함수 계약

F02는 함수를 소유하지 않는다. 이 파일들을 읽는 함수는 소유 feature의 문서에 있다.

| 함수(파일) | 읽는 파일 | 소유 | 문서 |
|-------------|-----------|------|------|
| `skill_excluded`, `conflict_winner` (`lib/common.sh`) | `skill-excludes.md`, `skill-name-conflicts.md` | F06 | [F06 api_spec](../link-management/api_spec.md) 5.2절 |
| `sections`, `fields_of`, `purpose_of`, `note_of`, `repo_copy` (`scripts/build-picker.py`) | `manifest-setup.md`, `manifest-by-purpose.md` | F03 | [F03 api_spec](../picker/api_spec.md) |
| `parse_setup`, `parse_ai_tools` (`install.sh`) | 설정 파일(샘플의 복사본) | F04 | [F04 api_spec](../setup-config/api_spec.md) |
| `install_repo`, `repo_on_hold`, `repo_tool_unsupported` (`lib/repos.sh`) | 없음(이름만 일치해야 함) | F05 | [F05 api_spec](../repo-install/api_spec.md) |

## 6. 출력 문구와 종료 코드

항목 이름이 어긋날 때 다른 feature의 코드가 내는 문구다. 문구는 코드 그대로이고, 원본 문서는 각 feature에 있다.

| 문구 (코드 그대로) | 스트림 | 함수 | 종료 | 어긋난 곳 |
|--------------------|--------|------|------|-----------|
| `ERROR: Unknown repo in setup file: <이름>` | stderr | `install_repo` | 1 | 설정 파일에 있는 이름이 `install_repo` 분기에 없음 |
| `purpose에 없는 항목: <이름>, <이름>` | stderr | `main` (`build-picker.py`) | 1 | `manifest-setup.md` 항목이 `manifest-by-purpose.md`에 없음 |
| `WARN: <이름>: 설치 보류 - <이유> (manifest-skill-origin.md 참고)` | stderr | `repo_on_hold` | 계속 | 보류 항목 3개(F05) |
| `WARN: <이름>: 도구 설치는 아직 자동화되지 않음 - manifest-tool-origin.md의 설치 방법을 직접 실행` | stderr | `repo_tool_unsupported` | 계속 | 도구 항목(F05) |
| `WARN: CONFLICT (linked by another source): <dest>` | stderr | `link_one` | 계속 | `skill-name-conflicts.md`에 없는 이름이 겹침(F06) |

## 7. 다른 feature와의 경계

| 계약 | 종류 | 방향 | 원본 문서 |
|------|------|------|-----------|
| `manifest-setup.md`(샘플) | 파일 | F02가 쓰고 F03이 읽음. F04는 에이전트가 복사해 설정 파일로 씀 | 이 문서 4.2절 |
| `manifest-skill-origin.md`, `manifest-tool-origin.md` | 파일 | F02가 쓰고 F05의 `install_repo` 분기 이름과 맞춤 | 이 문서 4.1·4.3절 |
| `manifest-by-purpose.md` | 파일 | F02가 쓰고 F03이 읽음(없는 항목이면 종료 1) | 이 문서 4.4절 |
| `skill-excludes.md`, `skill-name-conflicts.md` | 파일 | F02가 형식을 정하고 사용자가 결정. F06이 읽음 | 이 문서 4.5·4.6절 |
| 설정 파일의 체크 문법과 `# AI 툴 선택` 구역 | 텍스트 | F04가 정하고 F02 샘플이 따름 | [F04 api_spec](../setup-config/api_spec.md) |
| 항목 추가 절차 | 절차 | 사람·에이전트가 따름 | [AGENTS.md](../../../AGENTS.md) "저장소 추가 절차" |

## 8. 불일치

고치지 않고 표시만 한다. 번호는 [feature_set.md](../feature_set.md)의 "불일치 목록"을 따른다. 이 feature의 불일치(N16·N19·N20)는 모두 해결되어 이 절에서 뺐다. 지금 이 feature에 남은 불일치는 없다.


## 9. 확인 방법

```sh
# 개수와 번호: 지금 값은 스킬 52, 도구 30, 샘플 82
grep -c '^## [0-9]' manifest-skill-origin.md manifest-tool-origin.md manifest-setup.md
# 용도별 문서의 행 수가 항목 수와 같은지(기대: 82, 82)
grep -cE '^\| [^|]+ \| (스킬|도구) #[0-9]+ \|' manifest-by-purpose.md; grep -c '^## [0-9]' manifest-setup.md
# 옛 위치 이름이 남지 않았는지(기대: 출력 없음)
grep -n 'openskill/repos\|\.install-links' manifest-setup.md skill-name-conflicts.md
# 시험: PASS discrepancy2 N16 N17 N18 N19 N20 N21
bash tests/discrepancy2_test.sh
# 이름과 번호가 원본과 샘플에서 같은지: 출력이 없으면 통과
diff <(cat manifest-skill-origin.md manifest-tool-origin.md | grep -E '^## [0-9]+\. ') <(grep -E '^## [0-9]+\. ' manifest-setup.md)
# 이름이 install_repo 분기에 있는지: 출력이 없으면 통과 (분기 줄은 `이름)` 또는 `|이름` 꼴)
for n in $(grep -hE '^## [0-9]+\. ' manifest-skill-origin.md manifest-tool-origin.md | sed -E 's/^## [0-9]+\. //'); do
  sed -n '/^install_repo()/,/^}/p' lib/repos.sh | grep -qE "(^ +|\|)${n}(\)|\||$)" || echo "NO BRANCH $n"; done
# 읽는 쪽 문구가 코드에 있는지: 출력이 없으면 통과
for s in "Unknown repo in setup file: " "purpose에 없는 항목: " "설치 보류 - " "도구 설치는 아직 자동화되지 않음"; do
  grep -qF -- "$s" lib/repos.sh scripts/build-picker.py || echo "NOT IN CODE: $s"; done
```

`build-picker.py`는 `picker.html`을 덮어쓰므로 저장소 사본(`mktemp -d`에 `manifest-*.md`와 `scripts/`를 복사)에서만 실행한다. 파일 문구를 바꾼 뒤 읽는 쪽이 어긋나는지 보려면 그 사본에서 `manifest-by-purpose.md`의 한 행 이름을 바꾸고 실행한다. `purpose에 없는 항목: <이름>`과 종료 1이 나온다.
