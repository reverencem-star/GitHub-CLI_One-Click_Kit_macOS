#!/bin/zsh
# macOS port of SoDam AI Studio's GitHub CLI One-Click Kit.
# See LICENSE and NOTICE in the distribution. Modified for macOS.

# Finder's environment may not include the Homebrew installation directory.
if ! command -v brew >/dev/null 2>&1; then
  for brew_bin in /opt/homebrew/bin /usr/local/bin; do
    if [[ -x "$brew_bin/brew" ]]; then
      export PATH="$PATH:$brew_bin"
      break
    fi
  done
fi
if command -v brew >/dev/null 2>&1; then
  brew_prefix="$(brew --prefix 2>/dev/null)"
  if [[ -n "$brew_prefix" && -d "$brew_prefix/bin" ]]; then
    export PATH="$PATH:$brew_prefix/bin"
  fi
fi
rehash
cd "$HOME" 2>/dev/null || cd /
resource_dir="${0:A:h}"

ask() {
  REPLY=''
  read -r "REPLY?  $1 " || return 1
}

pause_menu() {
  print
  read -r 'REPLY?  Enter를 누르면 계속합니다...' || true
}

confirm() {
  local answer
  print "\n  $1"
  read -r 'answer?  계속하려면 YES를 입력하세요: ' || return 1
  if [[ "$answer" != YES ]]; then
    print '  취소했습니다.'
    return 1
  fi
}

have_gh() { command -v gh >/dev/null 2>&1; }

run_gh() {
  if ! have_gh; then
    print '\n  GitHub CLI를 찾을 수 없습니다. 설치하기.command 또는 메뉴 [i]를 실행하세요.'
    return 1
  fi
  print
  gh "$@"
  local exit_code=$?
  if (( exit_code != 0 )); then
    print "\n  명령이 완료되지 않았습니다 (종료 코드: $exit_code). 위 안내를 확인하세요."
  fi
  return $exit_code
}

one_arg() {
  local prompt="$1"
  shift
  ask "$prompt" || return
  local value="$REPLY"
  [[ -n "$value" ]] || { print '  취소했습니다.'; return; }
  run_gh "$@" "$value"
}

confirmed_arg() {
  local prompt="$1" warning="$2" yes_flag="$3"
  shift 3
  ask "$prompt" || return
  local value="$REPLY"
  [[ -n "$value" ]] || { print '  취소했습니다.'; return; }
  confirm "$warning: $value" || return
  if [[ "$yes_flag" == yes ]]; then
    run_gh "$@" "$value" --yes
  else
    run_gh "$@" "$value"
  fi
}

install_gh() {
  print '\n━━━ GitHub CLI 설치 ━━━'
  if ! command -v brew >/dev/null 2>&1; then
    if have_gh; then
      print '  GitHub CLI가 이미 설치되어 있습니다.'
      gh --version
      print '  Homebrew를 찾지 못해 이 키트에서 업데이트할 수 없습니다.'
      return
    fi
    print '  Homebrew가 필요합니다. 공식 안내에 따라 설치한 뒤 이 설치기를 다시 실행하세요.'
    ask 'Homebrew 공식 설치 페이지를 열까요? [y/N]:' || return
    [[ "$REPLY" == [yY] ]] && open 'https://brew.sh/'
    return 0
  fi
  if brew list --versions gh >/dev/null 2>&1; then
    print '  Homebrew로 설치된 GitHub CLI를 확인했습니다. 업데이트를 확인합니다.'
    brew upgrade gh || { print '  업데이트에 실패했습니다. 위 오류를 확인하세요.'; return 1; }
  elif have_gh; then
    print '  GitHub CLI가 이미 설치되어 있으나 현재 Homebrew에서는 관리하지 않습니다.'
    gh --version
    print '  기존 설치를 변경하지 않습니다. 기존 설치 방법으로 업데이트하세요.'
    return
  else
    print '  Homebrew로 GitHub CLI를 설치합니다. 인터넷 연결이 필요합니다.'
    brew install gh || { print '  설치에 실패했습니다. 위 오류를 확인하세요.'; return 1; }
  fi
  rehash
  if have_gh; then
    print '\n  설치 확인:'
    gh --version
    print '  시작하기.command를 열고 [17] 쉬운 시작을 선택하세요.'
  else
    print '  설치가 끝났지만 이 창에서 gh를 찾지 못했습니다. 터미널을 다시 열어 확인하세요.'
    return 1
  fi
}

update_gh() {
  if ! command -v brew >/dev/null 2>&1 || ! brew list --versions gh >/dev/null 2>&1; then
    print '  현재 Homebrew가 관리하는 gh를 찾지 못했습니다. 기존 설치 방법으로 업데이트하세요.'
    return 1
  fi
  brew upgrade gh || { print '  업데이트에 실패했습니다. 위 오류를 확인하세요.'; return 1; }
  rehash
  have_gh && gh --version
}

uninstall_gh() {
  print '\n━━━ GitHub CLI 제거 ━━━'
  if ! command -v brew >/dev/null 2>&1 || ! brew list --versions gh >/dev/null 2>&1; then
    print '  현재 Homebrew가 관리하는 gh가 없습니다. 수동 설치본은 원래 설치 방법으로 제거하세요.'
    print '  키체인, 로그인 정보, 설정 파일은 변경하지 않았습니다.'
    return
  fi
  local config_dir="${GH_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/gh}"
  local backup=no backup_dir item
  if [[ -d "$config_dir" ]]; then
    print "  현재 설정 폴더: $config_dir"
    ask '제거 전에 이 설정 폴더를 백업할까요? [y/N]:' || return
    [[ "$REPLY" == [yY] ]] && backup=yes
  fi
  print '  Homebrew의 gh를 제거합니다. 로그인과 설정은 기본적으로 유지됩니다.'
  confirm 'GitHub CLI를 제거합니다.' || return 0
  if [[ "$backup" == yes ]]; then
    backup_dir="$HOME/gh-config-backup-$(date +%Y%m%d-%H%M%S)"
    local suffix=0 candidate="$backup_dir"
    while [[ -e "$candidate" ]]; do
      (( suffix++ ))
      candidate="${backup_dir}-$suffix"
    done
    backup_dir="$candidate"
    if ! (umask 077; mkdir "$backup_dir") || ! cp -R "${config_dir:A}" "$backup_dir/gh"; then
      print '  백업에 실패하여 제거를 중단했습니다.'
      return 1
    fi
    print "  설정 백업: $backup_dir/gh"
    print '  백업에 민감한 설정이 포함될 수 있으므로 안전하게 보관하세요.'
  fi
  if ! brew uninstall gh; then
    print '  제거에 실패했습니다. 설정을 삭제하지 않았습니다.'
    return 1
  fi
  rehash
  print '\n  Homebrew의 gh를 제거했습니다.'
  if have_gh; then
    print "  참고: 다른 gh 실행 파일이 여전히 발견됩니다: $(command -v gh)"
  fi
  print '  다음 기본 위치의 gh 설정, 확장 기능과 캐시를 선택적으로 삭제할 수 있습니다:'
  local -a data_dirs
  data_dirs=("$HOME/.config/gh" "$HOME/.cache/gh" "$HOME/.local/share/gh" "$HOME/.local/state/gh" "$HOME/Library/Caches/gh")
  for item in "${data_dirs[@]}"; do
    [[ -e "$item" || -L "$item" ]] && print "    $item"
  done
  if [[ -n "$GH_CONFIG_DIR" || -n "$XDG_CONFIG_HOME" ]]; then
    print '  GH_CONFIG_DIR/XDG_CONFIG_HOME으로 지정된 사용자 정의 경로는 자동 삭제하지 않습니다.'
  fi
  if confirm '위 기본 경로의 데이터를 삭제합니다. 키체인 인증 정보는 삭제하지 않습니다.'; then
    for item in "${data_dirs[@]}"; do
      if [[ -e "$item" || -L "$item" ]]; then
        if ! /bin/rm -rf "$item"; then
          print "  삭제 실패: $item"
          return 1
        fi
      fi
    done
    print '  기본 경로의 gh 데이터를 삭제했습니다.'
  else
    print '  설정과 캐시는 그대로 유지했습니다.'
  fi
  print '  로그인 정보는 macOS 키체인에 남을 수 있습니다. 로그아웃은 제거 전에 로그인 관리 메뉴에서 실행하세요.'
}

change_directory() {
  print '\n  PR·이슈 등은 선택한 폴더 안의 Git 저장소를 사용합니다.'
  print '  폴더의 전체 경로를 붙여 넣으세요. 복제한 저장소도 이 폴더에 만들어집니다.'
  ask '작업 폴더 경로 (Enter: 취소):' || return
  local target="$REPLY"
  [[ -n "$target" ]] || return
  [[ "$target" == '~' ]] && target="$HOME"
  [[ "$target" == '~/'* ]] && target="$HOME/${target#\~/}"
  if [[ -d "$target" ]] && cd "$target"; then
    print "  작업 폴더: $PWD"
  else
    print '  폴더를 열 수 없습니다. 경로를 확인하세요.'
  fi
}

sub_menu() {
  local group="$1" choice value value2
  while true; do
    print
    case "$group" in
      auth) print '━━━ 로그인 관리 ━━━
  [1] 브라우저 로그인  [2] 로그인 방식 선택  [3] Enterprise 로그인
  [4] 로그인 상태      [5] 로그아웃          [6] 토큰 보기
  [7] 권한 새로고침    [8] 계정 전환         [0] 뒤로' ;;
      repo) print "━━━ 저장소 작업 ━━━  현재 폴더: $PWD
  [1] 복제        [2] 만들기       [3] 내 목록       [4] 정보 보기
  [5] 포크        [6] 이름 변경    [7] 삭제          [8] 브라우저로 열기
  [9] 내 활동    [10] 보관         [0] 뒤로" ;;
      pr) print "━━━ 풀 리퀘스트 ━━━  현재 폴더: $PWD
  [1] 목록     [2] 만들기    [3] 보기       [4] 체크아웃
  [5] 병합     [6] 닫기      [7] 다시 열기  [8] 변경내용
  [9] 상태    [10] 준비완료 [11] 리뷰      [12] 검사    [0] 뒤로" ;;
      issue) print "━━━ 이슈 작업 ━━━  현재 폴더: $PWD
  [1] 목록      [2] 만들기   [3] 보기       [4] 닫기
  [5] 다시 열기 [6] 수정     [7] 댓글       [8] 상태
  [9] 고정     [10] 이동    [11] 라벨 관리  [0] 뒤로" ;;
      gist) print '━━━ Gist ━━━
  [1] 목록  [2] 비공개 만들기  [3] 공개 만들기  [4] 보기
  [5] 수정  [6] 삭제           [7] 복제         [0] 뒤로' ;;
      release) print "━━━ 릴리스 ━━━  현재 폴더: $PWD
  [1] 목록  [2] 만들기  [3] 보기  [4] 내려받기  [5] 수정  [6] 삭제  [0] 뒤로" ;;
      workflow) print "━━━ 워크플로 / Actions ━━━  현재 폴더: $PWD
  [1] 실행 목록  [2] 실행 보기  [3] 실시간 보기  [4] 실패 재실행  [5] 실행 취소
  [6] 워크플로 목록  [7] 실행  [8] 결과물 내려받기  [9] 로그  [0] 뒤로" ;;
      keys) print '━━━ SSH / GPG 키 ━━━
  [1] SSH 목록  [2] SSH 추가  [3] SSH 삭제
  [4] GPG 목록  [5] GPG 추가  [6] GPG 삭제  [0] 뒤로' ;;
      ext) print '━━━ 확장 기능 ━━━
  [1] 목록  [2] 설치  [3] 업그레이드  [4] 전체 업그레이드
  [5] 제거  [6] 만들기  [7] 둘러보기  [0] 뒤로' ;;
      config) print '━━━ 설정 / 별칭 ━━━
  [1] 설정 목록  [2] 설정 보기  [3] 설정 변경  [4] 별칭 목록
  [5] 별칭 만들기  [6] 별칭 삭제  [7] 별칭 가져오기  [0] 뒤로' ;;
      search) print '━━━ GitHub 검색 ━━━
  [1] 저장소  [2] 이슈  [3] PR  [4] 코드  [5] 커밋  [0] 뒤로' ;;
      codespace) print '━━━ Codespace ━━━
  [1] 목록  [2] 만들기  [3] SSH 접속  [4] VS Code
  [5] 중지  [6] 삭제    [7] 로그      [0] 뒤로' ;;
      api) print '━━━ API 호출 (고급) ━━━
  [1] GET  [2] POST  [3] 내 정보  [4] 사용량 제한  [5] GraphQL  [0] 뒤로' ;;
      version) print '━━━ 버전 / 업데이트 ━━━
  [1] Homebrew 업데이트  [2] 자세한 버전 정보  [0] 뒤로' ;;
      label) print '━━━ 라벨 관리 ━━━
  [1] 목록  [2] 만들기  [3] 삭제  [0] 뒤로' ;;
    esac
    read -r 'choice?  선택: ' || return
    [[ "$choice" == 0 ]] && return
    case "$group:$choice" in
      auth:1) run_gh auth login --web ;;
      auth:2) run_gh auth login ;;
      auth:3) one_arg 'Enterprise 호스트:' auth login --hostname ;;
      auth:4) run_gh auth status ;;
      auth:5) confirm '로그아웃하면 인증 토큰이 철회될 수 있습니다.' && run_gh auth logout ;;
      auth:6) confirm '토큰이 화면에 표시됩니다. 다른 사람에게 보여주지 마세요.' && run_gh auth token ;;
      auth:7) run_gh auth refresh ;;
      auth:8) run_gh auth switch ;;
      repo:1) one_arg '복제할 저장소 (owner/repo 또는 URL):' repo clone ;;
      repo:2) run_gh repo create ;;
      repo:3) run_gh repo list --limit 30 ;;
      repo:4) ask '저장소 (owner/repo, Enter: 현재 저장소):' || return
              if [[ -n "$REPLY" ]]; then run_gh repo view "$REPLY"; else run_gh repo view; fi ;;
      repo:5) one_arg '포크할 저장소 (owner/repo):' repo fork ;;
      repo:6) ask '저장소 (owner/repo):' || return; value="$REPLY"
              if [[ -n "$value" ]]; then ask '새 이름:' || return; [[ -n "$REPLY" ]] && run_gh repo rename "$REPLY" -R "$value"; fi ;;
      repo:7) confirmed_arg '삭제할 저장소 (owner/repo):' '저장소를 영구 삭제합니다' yes repo delete ;;
      repo:8) run_gh browse ;;
      repo:9) run_gh status ;;
      repo:10) confirmed_arg '보관할 저장소 (owner/repo):' '저장소를 보관합니다' no repo archive ;;
      pr:1) run_gh pr list ;;
      pr:2) run_gh pr create ;;
      pr:3) one_arg 'PR 번호:' pr view ;;
      pr:4) one_arg 'PR 번호:' pr checkout ;;
      pr:5) confirmed_arg '병합할 PR 번호:' 'PR을 병합합니다' no pr merge ;;
      pr:6) one_arg '닫을 PR 번호:' pr close ;;
      pr:7) one_arg '다시 열 PR 번호:' pr reopen ;;
      pr:8) one_arg 'PR 번호:' pr diff ;;
      pr:9) run_gh pr status ;;
      pr:10) one_arg '준비 완료할 PR 번호:' pr ready ;;
      pr:11) one_arg '리뷰할 PR 번호:' pr review ;;
      pr:12) one_arg 'PR 번호:' pr checks ;;
      issue:1) run_gh issue list ;;
      issue:2) run_gh issue create ;;
      issue:3) one_arg '이슈 번호:' issue view ;;
      issue:4) one_arg '닫을 이슈 번호:' issue close ;;
      issue:5) one_arg '다시 열 이슈 번호:' issue reopen ;;
      issue:6) one_arg '수정할 이슈 번호:' issue edit ;;
      issue:7) ask '이슈 번호:' || return; value="$REPLY"
               if [[ -n "$value" ]]; then ask '댓글 내용:' || return; [[ -n "$REPLY" ]] && run_gh issue comment "$value" --body "$REPLY"; fi ;;
      issue:8) run_gh issue status ;;
      issue:9) one_arg '고정할 이슈 번호:' issue pin ;;
      issue:10) ask '이슈 번호:' || return; value="$REPLY"
                if [[ -n "$value" ]]; then ask '대상 저장소 (owner/repo):' || return; value2="$REPLY"; [[ -n "$value2" ]] && confirm "이슈 $value를 $value2로 이동합니다." && run_gh issue transfer "$value" "$value2"; fi ;;
      issue:11) sub_menu label; continue ;;
      label:1) run_gh label list ;;
      label:2) one_arg '새 라벨 이름:' label create ;;
      label:3) confirmed_arg '삭제할 라벨 이름:' '라벨을 삭제합니다' yes label delete ;;
      gist:1) run_gh gist list ;;
      gist:2) one_arg '파일 전체 경로:' gist create ;;
      gist:3) ask '공개할 파일 전체 경로:' || return; value="$REPLY"
              [[ -n "$value" ]] && confirm "이 파일을 공개 Gist로 게시합니다: $value" && run_gh gist create "$value" --public ;;
      gist:4) one_arg 'Gist ID 또는 URL:' gist view ;;
      gist:5) one_arg 'Gist ID:' gist edit ;;
      gist:6) confirmed_arg '삭제할 Gist ID:' 'Gist를 영구 삭제합니다' yes gist delete ;;
      gist:7) one_arg 'Gist ID 또는 URL:' gist clone ;;
      release:1) run_gh release list ;;
      release:2) confirmed_arg '릴리스 태그 (예: v1.0.0):' '릴리스를 게시합니다' no release create ;;
      release:3) ask '태그 (Enter: 최신):' || return
                 if [[ -n "$REPLY" ]]; then run_gh release view "$REPLY"; else run_gh release view; fi ;;
      release:4) one_arg '태그:' release download ;;
      release:5) one_arg '태그:' release edit ;;
      release:6) confirmed_arg '삭제할 태그:' '릴리스를 삭제합니다' yes release delete ;;
      workflow:1) run_gh run list ;;
      workflow:2) one_arg '실행 ID:' run view ;;
      workflow:3) one_arg '실행 ID:' run watch ;;
      workflow:4) ask '재실행할 ID:' || return; value="$REPLY"
                  [[ -n "$value" ]] && confirm "실패한 작업을 재실행합니다: $value" && run_gh run rerun "$value" --failed ;;
      workflow:5) confirmed_arg '취소할 실행 ID:' '실행을 취소합니다' no run cancel ;;
      workflow:6) run_gh workflow list ;;
      workflow:7) confirmed_arg '워크플로 이름 또는 파일명:' '워크플로를 실행합니다' no workflow run ;;
      workflow:8) one_arg '실행 ID:' run download ;;
      workflow:9) ask '실행 ID:' || return; [[ -n "$REPLY" ]] && run_gh run view "$REPLY" --log ;;
      keys:1) run_gh ssh-key list ;;
      keys:2) one_arg '공개키 파일 경로:' ssh-key add ;;
      keys:3) confirmed_arg 'SSH 키 ID:' 'SSH 키를 삭제합니다' yes ssh-key delete ;;
      keys:4) run_gh gpg-key list ;;
      keys:5) one_arg 'GPG 공개키 파일 경로:' gpg-key add ;;
      keys:6) confirmed_arg 'GPG 키 ID:' 'GPG 키를 삭제합니다' yes gpg-key delete ;;
      ext:1) run_gh extension list ;;
      ext:2) one_arg '확장 기능 (owner/gh-name):' extension install ;;
      ext:3) one_arg '확장 기능 이름:' extension upgrade ;;
      ext:4) run_gh extension upgrade --all ;;
      ext:5) confirmed_arg '확장 기능 이름:' '확장 기능을 제거합니다' no extension remove ;;
      ext:6) run_gh extension create ;;
      ext:7) run_gh extension browse ;;
      config:1) run_gh config list ;;
      config:2) one_arg '설정 키 (editor, git_protocol 등):' config get ;;
      config:3) ask '설정 키:' || return; value="$REPLY"
                if [[ -n "$value" ]]; then ask '값:' || return; [[ -n "$REPLY" ]] && run_gh config set "$value" "$REPLY"; fi ;;
      config:4) run_gh alias list ;;
      config:5) ask '별칭 이름:' || return; value="$REPLY"
                if [[ -n "$value" ]]; then ask '명령 (예: issue list --label=bug):' || return; [[ -n "$REPLY" ]] && run_gh alias set "$value" "$REPLY"; fi ;;
      config:6) confirmed_arg '삭제할 별칭:' '별칭을 삭제합니다' no alias delete ;;
      config:7) one_arg '별칭 파일 경로:' alias import ;;
      search:1) one_arg '검색어:' search repos ;;
      search:2) one_arg '검색어:' search issues ;;
      search:3) one_arg '검색어:' search prs ;;
      search:4) one_arg '검색어:' search code ;;
      search:5) one_arg '검색어:' search commits ;;
      codespace:1) run_gh codespace list ;;
      codespace:2) run_gh codespace create ;;
      codespace:3) run_gh codespace ssh ;;
      codespace:4) run_gh codespace code ;;
      codespace:5) run_gh codespace stop ;;
      codespace:6) confirm 'Codespace를 삭제합니다. 다음 화면에서 대상을 선택하세요.' && run_gh codespace delete ;;
      codespace:7) run_gh codespace logs ;;
      api:1) one_arg 'API 경로 (예: /user):' api ;;
      api:2) ask 'POST할 API 경로:' || return; value="$REPLY"
             [[ -n "$value" ]] && confirm "POST 요청을 보냅니다: $value" && run_gh api "$value" --method POST ;;
      api:3) run_gh api /user ;;
      api:4) run_gh api /rate_limit ;;
      api:5) ask 'GraphQL 질의:' || return; value="$REPLY"
             [[ -n "$value" ]] && confirm 'GraphQL 질의를 실행합니다. 데이터가 변경될 수 있습니다.' && run_gh api graphql -f "query=$value" ;;
      version:1) update_gh ;;
      version:2) run_gh --version ;;
      *) print '  메뉴 번호를 다시 확인하세요.' ;;
    esac
    pause_menu
  done
}

direct_command() {
  print '\n  gh 다음에 올 명령을 입력하세요. 셸 명령이나 파이프는 실행되지 않습니다.'
  print '  삭제 등 모든 작업이 가능하므로 실행 전 내용을 확인하세요. Enter만 누르면 돌아갑니다.'
  local -a arguments
  while true; do
    ask 'gh >' || return
    [[ -n "$REPLY" ]] || return
    arguments=("${(z)REPLY}")
    arguments=("${(@Q)arguments}")
    if confirm '위 gh 명령을 실행합니다.'; then run_gh "${arguments[@]}"; fi
  done
}

diagnose() {
  print '\n━━━ 문제 해결 ━━━'
  if have_gh; then gh --version; else print '  gh 없음: 설치하기.command를 실행하세요.'; fi
  if command -v brew >/dev/null 2>&1; then print '  Homebrew: 확인됨'; else print '  Homebrew: 없음 (https://brew.sh/)'; fi
  if /usr/bin/curl -fsSI --max-time 8 https://github.com/ >/dev/null 2>&1; then
    print '  GitHub 연결: 성공'
  else
    print '  GitHub 연결: 확인 실패 (인터넷 또는 방화벽을 확인하세요)'
  fi
  if have_gh && gh auth status >/dev/null 2>&1; then print '  로그인: 확인됨'; else print '  로그인: 확인되지 않음'; fi
  if git rev-parse --show-toplevel >/dev/null 2>&1; then
    print "  현재 Git 저장소: $(git rev-parse --show-toplevel)"
  else
    print "  현재 폴더: $PWD (Git 저장소가 아님)"
  fi
  print '  점검 결과에는 계정 이름이나 폴더 경로 등 개인 정보가 포함될 수 있습니다.'
  ask '버전과 로그인 상태를 파일로 저장할까요? [y/N]:' || return
  if [[ "$REPLY" == [yY] ]]; then
    local logfile="$HOME/gh-diagnostics-$(date +%Y%m%d-%H%M%S).txt"
    if [[ -e "$logfile" ]]; then print '  같은 이름의 파일이 있어 저장하지 않았습니다.'; return; fi
    (umask 077; { print 'GitHub CLI diagnostics'; print "Working directory: $PWD"; have_gh && gh --version; have_gh && gh auth status; } > "$logfile" 2>&1)
    print "  저장: $logfile"
    print '  다른 사람과 공유하기 전에 내용을 확인하세요.'
  fi
}

easy_start() {
  print '\n━━━ 쉬운 시작 ━━━'
  if ! have_gh; then
    print '  1단계: GitHub CLI가 필요합니다.'
    ask '설치를 시작할까요? [y/N]:' || return
    [[ "$REPLY" == [yY] ]] && install_gh
    have_gh || return
  fi
  if gh auth status >/dev/null 2>&1; then
    print '  1단계: 로그인 확인됨.'
  else
    print '  1단계: 로그인합니다. 표시되는 코드를 브라우저에서 승인하세요.'
    ask '지금 로그인할까요? [Y/n]:' || return
    [[ "$REPLY" != [nN] ]] && run_gh auth login --web
  fi
  print "\n  2단계: 현재 작업 폴더는 $PWD 입니다. 메인 메뉴 [d]에서 바꿀 수 있습니다."
  print '  [1] 저장소 복제  [2] 새 저장소 만들기  [3] 둘러보기'
  ask '선택 [1-3]:' || return
  case "$REPLY" in
    1) one_arg '저장소 (owner/repo 또는 URL):' repo clone ;;
    2) run_gh repo create ;;
  esac
  print '\n  3단계: 메인 메뉴에서 다른 작업을 선택하세요.'
}

main_menu() {
  local choice
  while true; do
    print "\n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print '  GitHub CLI 원클릭 키트 · macOS'
    print "  작업 폴더: $PWD"
    if have_gh; then print "  $(gh --version 2>/dev/null | head -n 1)"; else print '  GitHub CLI: 설치 필요'; fi
    print '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
  [1] 로그인 관리        [2] 저장소 작업      [3] 풀 리퀘스트
  [4] 이슈 작업          [5] Gist             [6] 릴리스
  [7] 워크플로/Actions   [8] SSH/GPG 키       [9] 확장 기능
 [10] 설정/별칭         [11] GitHub 검색     [12] Codespace
 [13] API 호출          [14] 버전/업데이트   [15] 직접 명령
 [16] 문제 해결         [17] 쉬운 시작
  [d] 작업 폴더 변경     [i] 설치             [u] 제거
  [h] 맥용 안내          [0] 종료'
    read -r 'choice?  선택: ' || return
    case "$choice" in
      1) sub_menu auth ;; 2) sub_menu repo ;; 3) sub_menu pr ;; 4) sub_menu issue ;;
      5) sub_menu gist ;; 6) sub_menu release ;; 7) sub_menu workflow ;; 8) sub_menu keys ;;
      9) sub_menu ext ;; 10) sub_menu config ;; 11) sub_menu search ;; 12) sub_menu codespace ;;
      13) sub_menu api ;; 14) sub_menu version ;; 15) direct_command; pause_menu ;;
      16) diagnose; pause_menu ;; 17) easy_start; pause_menu ;;
      [dD]) change_directory ;; [iI]) install_gh; pause_menu ;;
      [uU]) uninstall_gh; pause_menu ;;
      [hH]) open "$resource_dir/docs/README.mac.md" ;;
      0) print '  이용해 주셔서 감사합니다.'; return ;;
      *) print '  메뉴 번호를 다시 확인하세요.' ;;
    esac
  done
}

case "${1:-menu}" in
  menu) main_menu ;;
  install) install_gh; exit_code=$?; pause_menu; exit "$exit_code" ;;
  uninstall) uninstall_gh; exit_code=$?; pause_menu; exit "$exit_code" ;;
  *) print '  사용법: menu.sh [menu|install|uninstall]'; exit 2 ;;
esac
