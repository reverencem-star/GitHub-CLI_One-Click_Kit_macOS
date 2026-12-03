# GitHub CLI 원클릭 키트 — macOS

이 폴더는 Windows용 [GitHub CLI One-Click Kit](https://github.com/sodam-ai/GitHub-CLI_One-Click_Kit)을 Mac에 맞게 옮긴 **ZIP 완성 패키지**입니다. `gh`를 한국어 메뉴로 설치하고 사용할 수 있습니다. 이 키트는 GitHub의 공식 제품이 아닌 비공식 도우미입니다.

GitHub에서 받는다면 **[맥용 ZIP 다운로드](https://github.com/reverencem-star/GitHub-CLI_One-Click_Kit_macOS/releases/latest/download/GitHub-CLI_One-Click_Kit_macOS.zip)** 를 선택하세요.

## 준비물

- macOS가 설치된 Apple Silicon 또는 Intel Mac, 인터넷 연결, GitHub 계정
- [Homebrew](https://brew.sh/) — `gh` 설치와 업데이트에 필요합니다. Homebrew와 GitHub CLI는 이 ZIP에 포함되어 있지 않습니다. Homebrew가 없으면 설치 화면에서 공식 사이트를 열 수 있습니다. 지원 macOS 버전과 개발자 도구 요구사항은 [Homebrew 설치 안내](https://docs.brew.sh/Installation)를 확인하세요.
- 저장소 복제 등 Git 작업에는 Git과 필요한 경우 Xcode Command Line Tools가 필요합니다. 설치 안내가 나타나면 화면을 따라 주세요.

## 시작하기

1. ZIP을 압축 해제합니다. ZIP 안에서 직접 실행하지 마세요.
2. `설치하기.command`를 더블클릭합니다. Homebrew의 공식 `brew install gh` 방식으로 설치하며, 이미 Homebrew로 설치된 `gh`가 있으면 업데이트를 확인합니다.
3. `시작하기.command` 또는 `GitHubCLI.app`을 엽니다. 터미널의 한국어 메뉴에서 **[17] 쉬운 시작**을 선택해 로그인하세요. 브라우저에 일회용 코드를 입력하고 GitHub에서 승인하면 됩니다.
4. 저장소별 PR·이슈·Actions 등을 사용하려면 메인 메뉴 **[d] 작업 폴더 변경**에서 해당 Git 저장소 폴더의 전체 경로를 입력하세요. 처음 작업 폴더는 사용자 홈 폴더입니다. 복제한 저장소도 선택한 폴더 아래에 만들어집니다.

영문 이름이 편하면 `INSTALL.command`, `START.command`, `UNINSTALL.command`를 사용해도 됩니다. `.app`만 따로 옮겨도 메뉴가 열리며, 메뉴의 **[i] 설치**, **[u] 제거**를 사용할 수 있습니다.

### macOS 보안 경고가 보이면

Finder에서 파일을 **Control-클릭(또는 우클릭) → 열기**로 실행해 보세요. 차단이 계속되면 **시스템 설정 → 개인정보 보호 및 보안**에서 해당 파일의 열기 허용 안내를 확인하세요. 이 패키지는 서명·공증되지 않았습니다.

## 무엇을 할 수 있나요?

메인 메뉴는 원본처럼 로그인, 저장소, PR, 이슈, Gist, 릴리스, Actions, SSH/GPG 키, 확장 기능, 설정·별칭, 검색, Codespace, API, 버전·업데이트, 직접 명령, 문제 해결, 쉬운 시작의 **17개 기능**을 제공합니다. 일부 작업은 현재 폴더가 Git 저장소여야 하며 GitHub 계정 권한과 네트워크 연결이 필요합니다.

저장소·Gist·키 등 삭제, PR 병합, 워크플로 실행, 릴리스 게시 등은 `YES` 확인 후 진행합니다. 직접 명령과 API 요청은 GitHub 데이터에 영향을 줄 수 있으므로 입력 내용을 확인하세요. 로그아웃하면 GitHub CLI 토큰이 철회될 수 있습니다. 토큰을 화면에 표시한 경우 다른 사람에게 노출하지 마세요.

## 제거하기

1. GitHub에서 로그아웃하려면 **제거 전에** 시작 메뉴의 **[1] 로그인 관리 → [5] 로그아웃**을 선택하세요.
2. `제거하기.command`를 열어 필요한 경우 설정 백업을 선택하고 `YES`를 입력합니다. 이 도구는 **현재 Homebrew가 관리하는 `gh`만** 제거합니다. 다른 방식으로 설치한 `gh`는 해당 설치 방법으로 제거하세요.
3. 기본 경로의 설정·확장 기능·캐시를 지우려면 **두 번째 `YES`**를 입력합니다. 입력하지 않으면 유지됩니다. 별도로 지정한 설정 경로는 자동 삭제하지 않습니다.

제거해도 macOS 키체인의 인증 정보는 자동 삭제되지 않습니다. 백업에는 민감한 설정이 포함될 수 있으니 안전하게 보관하세요. 키트 폴더는 필요할 때 직접 휴지통으로 옮기면 됩니다.

## 구성

| 항목 | 역할 |
|---|---|
| `시작하기.command` / `START.command` | 한국어 메뉴 열기 |
| `설치하기.command` / `INSTALL.command` | Homebrew로 설치 또는 업데이트 |
| `제거하기.command` / `UNINSTALL.command` | Homebrew 설치본 제거와 선택적 데이터 정리 |
| `GitHubCLI.app` | 더블클릭으로 터미널 메뉴 실행. 앱 안에 실행 코드와 안내 문서 포함 |
| `docs/` | 원본 Windows용 한국어·영어 문서와 PDF. 실행 방법은 이 Mac 안내를 따르세요 |
| `README.md`, `README.mac.md` | Mac용 시작 안내 |
| `LICENSE`, `NOTICE` | Apache 2.0 라이선스 및 저작권·비제휴·변경 고지 |
| `tests/` | 개발자를 위한 격리 실행 검사 |

GitHub 저장소의 `windows/` 폴더에는 원본 Windows 키트도 보관되어 있습니다. Mac ZIP에는 포함되지 않습니다.

## 문제가 생기면

- 메뉴 **[16] 문제 해결**에서 설치·연결·로그인·작업 폴더를 확인하세요. 진단 파일을 저장하거나 공유하기 전에 계정 이름과 폴더 경로를 확인하세요.
- `gh`를 찾을 수 없으면 Homebrew 설치와 `설치하기.command` 실행 결과를 확인하고 터미널을 다시 열어 보세요. 이미 설치된 `gh`가 Homebrew 관리 대상이 아니면 기존 설치 방법으로 업데이트하세요.
- 폴더를 입력할 때는 Finder의 **정보 가져오기** 등으로 확인한 전체 경로를 그대로 붙여 넣으세요. 띄어쓰기는 그대로 입력할 수 있습니다.
- 공식 사용법: [GitHub CLI 매뉴얼](https://cli.github.com/manual/) · [Homebrew gh 패키지](https://formulae.brew.sh/formula/gh)

원본 저작권은 SoDam AI Studio에 있습니다. 이 Mac 포팅의 변경 사항과 고지는 `NOTICE`에, 전체 조건은 `LICENSE`에 있습니다.
