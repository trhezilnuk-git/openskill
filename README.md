# openskill

AI 코딩 툴(Claude, Codex, Gemini, Antigravity, Cline, Cursor)에 **같은 스킬을 한 번에 설치**해 주는 저장소입니다. 스킬 원본을 한 곳에 받아 두고, 고른 툴마다 바로가기(심볼릭 링크)로 연결합니다.

> **스킬이란?** AI 에이전트가 읽고 따르는 작업 설명서입니다. 예를 들어 "코드를 쓰기 전에 계획부터 세워라" 같은 내용이 들어 있습니다.

그림으로 보는 안내서: [docs/guide.html](docs/guide.html)(내려받아 브라우저로 열기, 한국어·영어) · Markdown [한국어](docs/guide/ko.md) / [English](docs/guide/en.md)

## 빠른 시작

필요한 프로그램은 `bash`, `git`, `python3`입니다. 일부 스킬은 `uv`나 Node.js도 필요합니다.

1. 저장소를 받습니다. 스킬 원본도 이 폴더에 저장되므로 오래 둘 위치를 고릅니다.
   ```bash
   git clone https://github.com/trhezilnuk-git/openskill.git
   ```
2. 그 폴더에서 AI 툴을 열고 **"스킬 설치해줘"** 라고 말합니다(처음 한 번). 설치 도우미 스킬 `openskill`이 들어갑니다. 직접 하려면 `./bootstrap.sh`를 실행합니다.
3. **스킬을 쓸 프로젝트 폴더**에서 AI 툴을 열고 `/openskill` 또는 **"스킬 설치해줘"** 라고 말합니다. 열리는 화면에서 고르고, 미리보기를 확인한 뒤 승인합니다.

| 고르는 값 | 뜻 |
|---|---|
| **전역** | 내 컴퓨터의 모든 프로젝트에서 씁니다 |
| **지역** | 지금 프로젝트에서만 씁니다 |
| **미설치** | 설치하지 않습니다(기본값) |

고를 수 있는 스킬 52개와 도구 30개는 [용도별 목록](manifest-by-purpose.md)에 있습니다.

## 다른 설치 방법

**웹 화면으로 (AI 없이):** 프로젝트 폴더에서 서버를 켜고, 출력된 `open:` 뒤의 파일을 엽니다.

```bash
python3 /path/to/openskill/scripts/serve-picker.py
```

**명령으로 직접:** 프로젝트 폴더에서 설정 파일 두 개를 만들고, 고를 항목을 `[x]`로 체크합니다.

```bash
cd /path/to/project
R=/path/to/openskill
cp -n $R/manifest-setup.md ~/.openskill/manifest-setup.local.md   # AI 툴, 전역 스킬
cp -n $R/manifest-setup.md manifest-setup.local.md                # 지역 스킬
```

체크를 저장한 뒤 설치합니다.

```bash
$R/install.sh --dry-run          # 미리보기
$R/install.sh                    # 설치
$R/install.sh --update           # 설치된 원본과 Claude 플러그인 최신화
$R/install.sh --prune            # 선택에서 뺀 스킬의 링크와 Claude 플러그인 지우기
$R/install.sh --link-only        # 링크만 다시 만들기
```

**매일 자동 갱신 (macOS):** 한 번 등록하면 매일 오전 6시에 이 저장소, 설치한 스킬 원본, Claude 플러그인을 묻지 않고 최신으로 바꿉니다. 문서 폴더 접근 창이 나오면 허용합니다.

```bash
$R/schedule.sh install   # 등록. 시각은 --at 07:30 처럼 바꾼다
$R/schedule.sh status    # 마지막 결과
$R/schedule.sh remove    # 해제
```

**지우기:** AI에게 **"스킬 초기화해줘"** 라고 말하거나, `$R/uninstall.sh --dry-run`으로 확인한 뒤 `$R/uninstall.sh`를 실행합니다. 되돌릴 기록은 `~/.openskill-backup/`에 남습니다. 설치 도우미도 지워지므로 남기려면 `--keep openskill`을 붙입니다.

## 주의할 점

- **이 저장소를 옮기거나 지우면 모든 링크가 끊어집니다.** 옮겼다면 `./bootstrap.sh`를 실행하고, 스킬을 설치한 프로젝트마다 `install.sh --link-only`를 실행하세요.
- 전역 선택과 초기화는 **모든 프로젝트**에 영향을 줍니다.
- 스킬은 다른 사람이 쓴 지시문이고, Claude 플러그인은 명령을 자동 실행하는 훅을 포함할 수 있습니다. 설치하기 전에 저장소를 확인하세요. 자동 갱신을 켜면 바뀐 내용이 검토 없이 들어옵니다. [되돌리는 방법](docs/guide/ko.md#갱신-되돌리기)이 안내서에 있습니다.
- Claude 플러그인형 스킬은 Claude가 복사본을 따로 둡니다. 원본을 고쳐도 Claude에는 반영되지 않습니다.
- `claude` 명령이 없으면 플러그인형 스킬은 스킬 파일만 연결되고 훅·에이전트·명령은 빠집니다.
- 상태 폴더가 `~/.openskill-install`에서 `~/.openskill`로 바뀌었습니다. 예전부터 쓰던 컴퓨터는 저장소를 갱신한 뒤 `./bootstrap.sh`를 한 번 실행하세요.
- `AGENTS.md`를 고친 뒤에는 `./bootstrap.sh`를 다시 실행해야 설치 도우미에 반영됩니다.

## 더 알아보기

| 문서 | 내용 |
|---|---|
| [안내서](docs/guide/ko.md) | 설치 방법, 동작 원리와 데이터 흐름도, `.venv`에서 시험하기, 문제 해결 |
| [AGENTS.md](AGENTS.md) | 설치 규칙과 AI가 따르는 절차 |
| [설계 문서](docs/design/feature_set.md) | 기능별 상세 설계와 데이터 흐름 |
| [스킬 목록](manifest-skill-origin.md) · [도구 목록](manifest-tool-origin.md) | 항목별 설명과 설치 방법 |
| [이름 충돌](skill-name-conflicts.md) · [제외 스킬](skill-excludes.md) | 같은 이름일 때의 결정, 링크하지 않는 스킬 |

## 라이선스

이 저장소는 [MIT 라이선스](LICENSE)입니다. 목록의 각 스킬과 도구는 각 저장소의 라이선스를 따릅니다.
