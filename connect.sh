#!/usr/bin/env bash
# stream-connect: one command on the server, one key to paste in the admin portal.
#
#   curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash
#
# It only calls commands of the streaming platform that is (or will be) installed on this server.
# Secrets are typed hidden and shown on the terminal only: never in a log, a command line, an address or standard output.
# Help: README.md, or  ... | sudo bash -s -- --help
set -Eeuo pipefail

# shellcheck disable=SC2317,SC2329  # some functions are called by traps only
stream_connect() {
  umask 022
  export LC_ALL=C.UTF-8 LANG=C.UTF-8

  # ---------------------------------------------------------------- settings (none of them is a secret)

  REPO="${STREAM_CONNECT_REPO:-NimeshPiyathissa/ZOOM-TO-YT-POWERED-VPS}"    # the private platform repository, owner/name
  BRANCH="${STREAM_CONNECT_BRANCH:-main}"
  ROOT="${STREAM_CONNECT_TEST_ROOT:-}"                                      # only the tests set this

  PASTE_AT="Admin portal > Streaming servers > Connect a server"
  RUN_AGAIN="curl -fsSL https://raw.githubusercontent.com/NimeshPiyathissa/stream-connect/main/connect.sh | sudo bash"

  # Where the platform keeps things
  ETC_DIR="$ROOT/etc/zoom-stream"
  APP_HOME="$ROOT/home/dashboard"
  PLATFORM_COMMAND="$ROOT/usr/local/bin/zoom-stream"
  RUN_DIR="$ROOT/run"                                                       # in memory: gone after a restart

  CURL=(curl -q -sS --proto '=https' --proto-redir '=https' --tlsv1.2 --connect-timeout 10)
  ACTION="" SETUP_ARGS=() WORK="" TTY="" TTY_STATE="" LOCK="" TOKEN="" TOKEN_IS_SAVED=no
  SRC="" DOMAIN="" VERSION="" LAST_CONTACT=""
  KEY="" KEY_KIND="" KEY_ID="" KEY_EXPIRES=0 KEY_SHOWN=no ROW_EXPIRES=0 ROW_STATE="" RESULT=""

  # ---------------------------------------------------------------- output

  say()   { printf '%s\n' "$*"; }
  title() { printf '\n%s\n' "$*"; }
  good()  { printf '  ✓ %s\n' "$*"; }
  note()  { printf '  • %s\n' "$*"; }
  bad()   { printf '  ✗ %s\n' "$1"; shift; local line; for line in "$@"; do printf '      %s\n' "$line"; done; }

  # fail WHAT_IS_WRONG WHAT_TO_DO... - every failure ends here
  fail() {
    { printf '\n  ✗ %s\n' "$1"; shift
      printf '    What to do: %s\n' "$1"; shift
      local line; for line in "$@"; do printf '                %s\n' "$line"; done; } >&2
    exit 1
  }

  show_help() {
    cat <<HELP
stream-connect - connects this streaming server to your admin portal

  $RUN_AGAIN

Without the menu (add this at the end of the command):   -s -- OPTION

  --install    empty server: install the streaming platform, then make the key
  --connect    the platform is already installed: make the key
  --new-key    the last key expired or was lost: make another one
  --check      show what works; changes nothing
  --help       this text

Settings, not secrets:
  --repo OWNER/NAME   the platform's repository (now: $REPO)
  --branch NAME       its branch (now: $BRANCH)
  -- ...              with --install: what follows goes to the platform's own setup, for example
                      --install -- --domain stream.example.com --new

Never put a token, key or passphrase on the command line. The script asks for them, hidden.
HELP
  }

  # ---------------------------------------------------------------- stopping

  cleanup() {
    local rc=$?
    trap - EXIT ERR
    [[ -z "$TTY_STATE" ]] || stty "$TTY_STATE" <&"$TTY" 2>/dev/null || true
    [[ -z "$WORK" ]] || rm -rf -- "$WORK"
    exit "$rc"
  }

  stopped() {
    trap - ERR
    trap '' INT TERM HUP
    { printf '\n\n'
      if [[ "$KEY_SHOWN" == yes ]]; then
        printf '  Stopped waiting. The %s stays valid until its time is over.\n' "$KEY_KIND"
        printf '  To see if the portal is connected, run the command again and choose Check.\n'
      else
        printf '  Stopped. It is safe to run the same command again.\n'
      fi; } >&2 2>/dev/null || true
    exit 130
  }

  unexpected() {
    local rc=$?
    (( BASH_SUBSHELL == 0 )) || exit "$rc"
    trap - ERR
    fail "Something unexpected went wrong (line $1)." "run the same command again; that is safe." \
      "If it stops here again, choose Check and see 'Problems and answers' in the README."
  }

  # ---------------------------------------------------------------- questions (from the terminal: standard input is the pipe)

  need_terminal() {
    if ! ( : <>/dev/tty ) 2>/dev/null; then
      fail "There is no terminal to ask questions and to show the key." \
        "sign in with SSH in a normal window and run the command there (with a remote command: ssh -t)." \
        "Only --check and --help work without a terminal."
    fi
    exec {TTY}<>/dev/tty
    TTY_STATE="$(stty -g <&"$TTY" 2>/dev/null || true)"
  }

  # ask VARIABLE PROMPT [hidden]
  ask() {
    local answer="" rc=0
    printf '%s' "$2" >&"$TTY"
    if [[ "${3:-}" == hidden ]]; then IFS= read -r -s -u "$TTY" answer || rc=$?; printf '\n' >&"$TTY"
    else IFS= read -r -u "$TTY" answer || rc=$?; fi
    (( rc == 0 )) || fail "The terminal was closed before there was an answer." "run the same command again."
    printf -v "$1" '%s' "$answer"
  }

  # yes_no PROMPT DEFAULT(y|n)
  yes_no() {
    local reply=""
    while true; do
      ask reply "  $1 $([[ "$2" == y ]] && printf '[Y/n]' || printf '[y/N]'): "
      case "${reply,,}" in
        y|yes) return 0 ;;
        n|no) return 1 ;;
        "") [[ "$2" == y ]]; return ;;
      esac
      say "  Please answer y or n."
    done
  }

  # ---------------------------------------------------------------- this server

  need_root() {
    [[ "$(id -u)" == 0 ]] || fail "This needs administrator rights." "put sudo before bash, as in the command:" "$RUN_AGAIN"
  }

  need_ubuntu() {
    local file="$ROOT/etc/os-release" name version
    name="$(sed -n 's/^ID=//p' "$file" 2>/dev/null | tr -d '"' || true)"
    version="$(sed -n 's/^VERSION_ID=//p' "$file" 2>/dev/null | tr -d '"' || true)"
    case "$name $version" in
      "ubuntu 22.04"|"ubuntu 24.04") UBUNTU="$version" ;;
      *) fail "This server runs ${name:-an unknown system} ${version}. Only Ubuntu 22.04 and 24.04 are supported. Nothing was changed." \
           "use a server with Ubuntu 22.04 or 24.04 (your provider's panel can rebuild an empty one)." ;;
    esac
  }

  only_one() {
    exec {LOCK}>"$RUN_DIR/stream-connect.lock"
    flock -n "$LOCK" || fail "stream-connect is already running in another window." "finish it there, or press Ctrl+C there, then run this again."
    rm -rf -- "$RUN_DIR"/stream-connect.*/                    # left by a run that was killed; the lock is a file and stays
    WORK="$(mktemp -d "$RUN_DIR/stream-connect.XXXXXXXX")"    # mktemp makes it readable by root only
  }

  # ---------------------------------------------------------------- the platform

  conf() { sed -n "s/^$1=//p" "$ETC_DIR/install.conf" 2>/dev/null | head -n1 || true; }

  # none | unfinished | installed
  platform_state() {
    local finished="$ETC_DIR/installer/setup.done"
    if [[ ! -f "$ETC_DIR/installer/installed" ]]; then
      if [[ -f "$finished" || -f "$ETC_DIR/installer/progress" ]]; then printf unfinished; else printf none; fi
    elif [[ -f "$finished" ]] && ! grep -qx backup "$finished"; then printf unfinished      # installed; later setup steps are missing
    else printf installed; fi
  }

  load_platform() {
    SRC="$(conf SRC_DIR)"; SRC="${SRC:-$ROOT/opt/zoom-stream}"
    DOMAIN="$(conf DOMAIN)"
    VERSION="$(git -C "$SRC" describe --tags --always 2>/dev/null || conf VERSION)"
  }

  # The platform's own command line, as its docs/API.md describes it.
  platform() {
    ( cd "$APP_HOME/app" && exec timeout --foreground 60 sudo -u dashboard "$APP_HOME/venv/bin/python" -m app.cli "$@" ) </dev/null
  }

  # Looks at the installed file, and never tries a command out: old versions take an unknown word for a user name.
  platform_has() { grep -qF "\"$1\"" "$APP_HOME/app/app/cli.py" 2>/dev/null; }
  can_make_key() { [[ -f "$SRC/setup.sh" ]] && platform_has connect-code && platform_has pair-code; }

  is_running() { [[ "$(systemctl is-active "$1" 2>/dev/null || true)" == active ]]; }

  # The two services that the connection needs.
  check_main_services() {
    local name ok=0
    for name in dashboard caddy; do
      if is_running "$name"; then good "Service $name is running"
      else bad "Service $name is not running" "Start it:  sudo systemctl restart $name" "Its log:   sudo journalctl -u $name -n 30"; ok=1; fi
    done
    return "$ok"
  }

  check_helper_services() {
    local uid name ok=0
    uid="$(id -u zoombot 2>/dev/null)" || { bad "The user of the streaming services is missing" "Run:  sudo bash $SRC/doctor.sh"; return 1; }
    for name in xvfb openbox audio-setup x11vnc novnc-proxy; do
      if [[ "$(sudo -u zoombot XDG_RUNTIME_DIR="/run/user/$uid" systemctl --user is-active "$name" </dev/null 2>/dev/null || true)" == active ]]; then
        good "Service $name is running"
      else bad "Service $name is not running" "More detail:  sudo bash $SRC/doctor.sh"; ok=1; fi
    done
    return "$ok"
  }

  has_domain() { [[ "$DOMAIN" =~ ^([a-z0-9-]+\.)+[a-z][a-z0-9-]+$ ]]; }

  # public: answers at its real address | local: only from inside this server | test: a test certificate | no
  https_state() {
    if "${CURL[@]}" -f --max-time 15 -o /dev/null "https://$DOMAIN/health" </dev/null 2>/dev/null; then printf public
    elif [[ "$(conf LE_STAGING)" == yes ]]; then printf test
    elif "${CURL[@]}" -f --max-time 15 -o /dev/null --resolve "$DOMAIN:443:127.0.0.1" "https://$DOMAIN/health" </dev/null 2>/dev/null; then printf local
    else printf no; fi
  }

  # A connected portal has saved its webhook address and holds an active API key.
  is_connected() {
    local hook keys line
    LAST_CONTACT=""
    platform_has webhook && platform_has api-key || return 1
    hook="$(platform webhook show 2>/dev/null)" && keys="$(platform api-key list 2>/dev/null)" || return 1
    [[ "$hook" =~ url:\ https:// ]] || return 1
    line="$(sed -n 's/^.*  last used \(.*[^ ]\)  active$/\1/p' <<<"$keys" | sort | tail -n1)"
    [[ -n "$line" ]] || return 1
    [[ "$line" == - ]] || LAST_CONTACT="$line"
  }

  # ---------------------------------------------------------------- the GitHub token

  # The token goes to curl through a pipe. github CODE_VARIABLE PATH FILE
  github() {
    local answer
    answer="$(printf 'header = "Authorization: Bearer %s"\n' "$TOKEN" |
      "${CURL[@]}" -L --max-redirs 3 --max-time 60 -K - -H 'Accept: application/vnd.github.raw+json' -o "$3" -w '%{http_code}' \
        "https://api.github.com/repos/$REPO$2" 2>/dev/null)" || true
    printf -v "$1" '%s' "${answer:-000}"
  }

  # Checks TOKEN by downloading the platform's setup.sh with it. On failure: PROBLEM and ADVICE.
  token_works() {
    local code=""
    PROBLEM="" ADVICE=""
    if [[ ! "$TOKEN" =~ ^[A-Za-z0-9_.-]{20,1000}$ ]]; then
      PROBLEM="That is not a GitHub token."; ADVICE="copy the whole token; it starts with github_pat_"; return 1
    fi
    github code "/contents/setup.sh?ref=$BRANCH" "$WORK/setup.sh"
    case "$code" in
      200) if [[ "$(head -n1 "$WORK/setup.sh")" == '#!'* ]] && bash -n "$WORK/setup.sh" 2>/dev/null; then return 0; fi
           PROBLEM="The download of the platform's setup.sh is damaged."; ADVICE="run the same command again." ;;
      401) PROBLEM="GitHub does not accept this token: it is wrong, expired or deleted."; ADVICE="make a new read-only token (the README shows how)." ;;
      403|404)
        github code "" /dev/null
        if [[ "$code" == 200 ]]; then
          PROBLEM="The token cannot read setup.sh on the branch '$BRANCH'."
          ADVICE="give the token the permission 'Contents: Read-only', and check the branch name."
        else
          PROBLEM="The token may not read the repository $REPO."
          ADVICE="make a token for exactly this repository with 'Contents: Read-only' (the README shows how)."
        fi ;;
      000) PROBLEM="GitHub cannot be reached from this server."; ADVICE="check the server's internet connection, then run the same command again." ;;
      *)   PROBLEM="GitHub answered with an error ($code)."; ADVICE="wait a few minutes, then run the same command again." ;;
    esac
    rm -f -- "$WORK/setup.sh"
    return 1
  }

  # Sets TOKEN to one that works: the one the platform keeps for its updates, or a typed one.
  get_token() {
    local try
    TOKEN_IS_SAVED=no
    if [[ -s "$ETC_DIR/github.token" ]]; then
      IFS= read -r TOKEN <"$ETC_DIR/github.token" || true
      if token_works; then TOKEN_IS_SAVED=yes; good "The GitHub token saved on this server works"; return 0; fi
      note "The GitHub token saved on this server does not work any more."
    fi
    say "  The platform is in a private repository. Its read-only GitHub token is needed (the README shows how to make one)."
    for try in 1 2 3; do
      ask TOKEN "  GitHub token (not shown): " hidden
      TOKEN="${TOKEN//[[:space:]]/}"
      if token_works; then good "The token works"; return 0; fi
      TOKEN=""
      (( try < 3 )) || break
      bad "$PROBLEM" "What to do: $ADVICE"
    done
    fail "$PROBLEM Nothing was changed." "$ADVICE"
  }

  write_token_file() { ( umask 077; printf '%s\n' "$TOKEN" >"$WORK/token" ); }

  # ---------------------------------------------------------------- 1. install

  install_platform() {
    local rc=0 args=(--repo "https://github.com/$REPO.git" --ref "$BRANCH")
    title "Installing the streaming platform"
    get_token
    if [[ "$TOKEN_IS_SAVED" == no ]]; then write_token_file; args+=(--github-token-file "$WORK/token"); fi
    TOKEN=""
    say "  The platform's own setup starts now. It asks its own questions and takes about 15 to 25 minutes."
    say "  If it stops, run the same command again: it continues where it stopped."
    bash "$WORK/setup.sh" "${args[@]}" "${SETUP_ARGS[@]}" <&"$TTY" >&"$TTY" 2>&1 {LOCK}>&- || rc=$?
    rm -f -- "$WORK/token"
    if (( rc != 0 )) || [[ "$(platform_state)" != installed ]]; then
      fail "The platform's setup did not finish. Its own message is above." \
        "do what that message says, then run the same command again and choose 1. It continues where it stopped."
    fi
    title "The platform is installed"
    say "  The code that setup printed above is cancelled now. Use only the key at the end of this screen."
  }

  # ---------------------------------------------------------------- 2. checks before a key is made

  prepare() {
    local state="" try
    load_platform
    title "Checking this server"
    good "Ubuntu $UBUNTU"
    good "Platform version ${VERSION:-unknown}"
    check_main_services || fail "A service that the connection needs is not running. No key was made." \
      "start it with the command shown above, wait a minute, then run this again."
    has_domain || fail "This server has no domain name yet, so the portal cannot reach it. No key was made." \
      "give it one with the platform's own command, then run this again:" "sudo bash $SRC/set-domain.sh stream.example.com"
    for try in 1 2 3; do
      state="$(https_state)"
      [[ "$state" == no && "$try" -lt 3 ]] || break
      note "https://$DOMAIN does not answer yet. Trying again..."
      sleep 5
    done
    case "$state" in
      public) good "https://$DOMAIN answers" ;;
      local)
        bad "https://$DOMAIN answers inside this server, but not at its public address." \
          "Some providers block this test although everything is fine. Otherwise the DNS record or the" \
          "provider's firewall (TCP 80 and 443) is wrong. Check:  sudo bash $SRC/set-domain.sh --check"
        yes_no "Make the key anyway?" n || fail "Stopped. No key was made." "check the DNS record and the firewall, then run this again." ;;
      test) fail "https://$DOMAIN has only a test certificate, which the portal does not accept. No key was made." \
              "get a real one, then run this again:" "sudo bash $SRC/set-domain.sh $DOMAIN" ;;
      *) fail "https://$DOMAIN does not answer. No key was made." \
           "check that the DNS record points to this server and that TCP 80 and 443 are open at your provider:" \
           "sudo bash $SRC/set-domain.sh --check" "A new certificate can take a few minutes. Then run this again." ;;
    esac
  }

  # ---------------------------------------------------------------- 3. an older platform

  can_read_updates() { timeout --foreground 60 git -C "$SRC" ls-remote origin "refs/heads/$BRANCH" </dev/null >/dev/null 2>&1; }

  update_platform() {
    local rc=0
    title "Updating the platform to the newest version of the branch '$BRANCH'"
    export GIT_TERMINAL_PROMPT=0
    if ! can_read_updates; then
      get_token
      write_token_file; TOKEN=""
      # Git asks this helper for the password, so the token is in no address and no command line. github.com only.
      ( umask 077
        printf '%s\n' '#!/bin/sh' "case \"\$1\" in" \
          "  Username*//github.com\\'*) echo x-access-token ;;" \
          "  Password*[/@]github.com\\'*) cat '$WORK/token' ;;" 'esac' >"$WORK/askpass"
        chmod 700 "$WORK/askpass" )
      export GIT_ASKPASS="$WORK/askpass"
      can_read_updates || fail "The platform's folder on this server cannot be updated with this token. Nothing was changed." \
        "look where it was downloaded from:" "sudo git -C $SRC remote -v"
    fi
    say "  The platform's own updater starts now. It makes a backup first and goes back by itself if something fails."
    say "  Ctrl+C is switched off until it has finished."
    trap '' INT
    bash "$SRC/update.sh" --ref "$BRANCH" <&"$TTY" >&"$TTY" 2>&1 {LOCK}>&- || rc=$?
    trap stopped INT
    unset GIT_ASKPASS GIT_TERMINAL_PROMPT
    rm -f -- "$WORK/token" "$WORK/askpass"
    (( rc == 0 )) || fail "The update did not succeed. The updater's own message is above." "do what that message says, then run this again."
    load_platform
    can_make_key || fail "The platform still cannot make the new key (the update was cancelled, or '$BRANCH' does not have it)." \
      "run this again and choose the update, or the older pair code."
    good "Updated to $VERSION"
  }

  old_version() {
    local choice=""
    title "This platform version is too old for the new key"
    say "  1) Update the platform, then make the new key (recommended)"
    if platform_has pair-code; then say "  2) Do not update: show the older pair code and the server address. The portal accepts them too."
    else say "     (This version is too old for the older pair code as well.)"; fi
    say "  0) Stop"
    while true; do
      ask choice "  Your choice: "
      case "$choice" in
        1) update_platform; prepare; KEY_KIND="connection key"; return 0 ;;
        2) if platform_has pair-code; then KEY_KIND="pair code"; return 0; fi ;;
        0) say "  Stopped. Nothing was changed."; exit 0 ;;
      esac
      say "  Please type one of the numbers above."
    done
  }

  # ---------------------------------------------------------------- 4. the key

  newest_row() { platform pair-code list 2>/dev/null | awk '/^ *[0-9]+  created / {id = $1} END {print id + 0}'; }

  # read_row ID - sets ROW_EXPIRES and ROW_STATE from the platform's own list of codes
  read_row() {
    local list line
    list="$(platform pair-code list 2>/dev/null)" || return 1
    while IFS= read -r line; do
      [[ "$line" =~ ^\ *$1\ \ created\ .*\ \ expires\ ([-0-9]+\ [:0-9]+Z)\ \ (.*)$ ]] || continue
      ROW_STATE="${BASH_REMATCH[2]}"
      ROW_EXPIRES="$(date -u -d "${BASH_REMATCH[1]}" +%s)" || return 1
      return 0
    done <<<"$list"
    return 1
  }

  # Both commands print the code once. It stays in this script's memory.
  make_key() {
    local before after out="" pattern
    before="$(newest_row)" || fail "The platform does not answer. No key was made." "restart it, wait a minute, then run this again:" "sudo systemctl restart dashboard"
    if [[ "$KEY_KIND" == "pair code" ]]; then
      pattern='ZS(-[A-Z2-9]{4}){3}'
      out="$(platform pair-code create --ttl-minutes 30 2>&1)" || true
    else
      pattern='ZSC1\.[A-Za-z0-9_-]+\.[0-9a-f]{6}'
      if [[ -x "$PLATFORM_COMMAND" ]]; then out="$(timeout --foreground 120 "$PLATFORM_COMMAND" connect-code </dev/null 2>&1)" || true
      else out="$(ZS_CLONE_DIR="$SRC" timeout --foreground 120 bash "$SRC/setup.sh" connect-code </dev/null 2>&1)" || true; fi
    fi
    if [[ ! "$out" =~ $pattern ]]; then
      printf '\n%s\n' "$out" | sed -E 's/ZS(C[0-9]+)?[.-][^ ]+/[hidden]/g' >&2      # the platform's own reason
      fail "The platform did not make a $KEY_KIND." "do what its message above says. If there is none:  sudo systemctl restart dashboard"
    fi
    KEY="${BASH_REMATCH[0]}"; out=""
    after="$(newest_row)" || after=0
    if (( after <= before )) || ! read_row "$after"; then
      KEY=""; fail "The platform made a $KEY_KIND but does not list it, so it is not shown." "run this again. The unused one expires by itself."
    fi
    KEY_ID="$after" KEY_EXPIRES="$ROW_EXPIRES"
  }

  clock() { local s=$(( $1 > 0 ? $1 : 0 )); printf '%d:%02d' $((s / 60)) $((s % 60)); }

  # To the terminal itself, so the key is not in a file when someone saves this script's output.
  show_key() {
    local line="======================================================================"
    { printf '\n%s\n' "$line"
      if [[ "$KEY_KIND" == "pair code" ]]; then
        printf '  OLDER PAIR CODE (not the new connection key)\n\n'
        printf '  Server address:\n\nhttps://%s\n\n  Pair code:\n\n%s\n\n' "$DOMAIN" "$KEY"
        printf '  Time left:    %s minutes. It works once.\n' "$(clock $((KEY_EXPIRES - EPOCHSECONDS)))"
        printf '  Paste both:   %s\n' "$PASTE_AT"
      else
        printf '  CONNECTION KEY - copy the whole line\n\n%s\n\n' "$KEY"
        printf '  Time left:    %s minutes. It works once.\n' "$(clock $((KEY_EXPIRES - EPOCHSECONDS)))"
        printf '  Paste it in:  %s\n' "$PASTE_AT"
      fi
      printf '%s\n' "$line"; } >&"$TTY"
    KEY="" KEY_SHOWN=yes
  }

  # Sets RESULT: used | expired | cancelled
  wait_for_portal() {
    local tick=0 misses=0 left
    while true; do
      left=$((KEY_EXPIRES - EPOCHSECONDS))
      if (( tick % 4 == 0 || left <= 0 )); then
        if read_row "$KEY_ID"; then
          misses=0
          case "$ROW_STATE" in
            used*) sleep 2                                  # the platform frees the code again when the exchange fails
                   if read_row "$KEY_ID" && [[ "$ROW_STATE" == used* ]]; then RESULT=used; break; fi ;;
            revoked*) RESULT=cancelled; break ;;
            *) if (( left <= 0 )); then RESULT=expired; break; fi ;;
          esac
        elif (( ++misses >= 5 )); then
          printf '\r\033[K' >&"$TTY"
          fail "The platform stopped answering, so this window cannot see if the portal is connected." \
            "look in the portal, or run the command again and choose Check. The $KEY_KIND stays valid until its time is over."
        fi
      fi
      printf '\r\033[K  Waiting for the portal... %s left. Ctrl+C is safe.' "$(clock "$left")" >&"$TTY"
      tick=$((tick + 1))
      sleep 1
    done
    printf '\r\033[K' >&"$TTY"
  }

  key_and_wait() {
    while true; do
      make_key
      show_key
      wait_for_portal
      KEY_SHOWN=no
      case "$RESULT" in
        used) printf '\n  ✓ Connected. The portal has used the %s.\n\n' "$KEY_KIND"; return 0 ;;
        expired) printf '\n  ✗ The %s has expired. It was not used and does not work any more.\n' "$KEY_KIND" ;;
        cancelled) printf '\n  ✗ The %s was cancelled: a newer one was made on this server.\n' "$KEY_KIND" ;;
      esac
      yes_no "Make a new one now?" y || { say "  Stopped. For a new one, run the command again and choose 3."; return 0; }
    done
  }

  connect() {
    KEY_KIND="connection key"
    prepare
    if [[ "$ACTION" == connect ]] && is_connected; then
      note "A portal is already connected${LAST_CONTACT:+ (last contact $LAST_CONTACT)}. A new key replaces that connection when it is used."
      yes_no "Make a new key anyway?" n || { say "  Nothing was changed."; return 0; }
    fi
    can_make_key || old_version
    key_and_wait
  }

  # ---------------------------------------------------------------- 5. check (changes nothing)

  check() {
    local problems=0 out="" made=""
    title "Check"
    good "Ubuntu $UBUNTU"
    case "$(platform_state)" in
      none) bad "The streaming platform is not installed" "Run the command again and choose 1 (Install and connect)."; return 1 ;;
      unfinished) bad "The platform's setup has not finished" "Run the command again and choose 1. It continues where it stopped."; return 1 ;;
    esac
    load_platform
    if can_make_key; then good "Platform version ${VERSION:-unknown}"
    else note "Platform version ${VERSION:-unknown}: too old for the new key. Choose 2 to update it."; fi
    check_main_services || problems=1
    check_helper_services || problems=1

    if ! has_domain; then bad "HTTPS: this server has no domain name" "Give it one:  sudo bash $SRC/set-domain.sh stream.example.com"; problems=1
    else
      case "$(https_state)" in
        public) good "HTTPS: https://$DOMAIN answers" ;;
        local) bad "HTTPS: https://$DOMAIN answers only inside this server" "Check:  sudo bash $SRC/set-domain.sh --check"; problems=1 ;;
        test) bad "HTTPS: only a test certificate" "Get a real one:  sudo bash $SRC/set-domain.sh $DOMAIN"; problems=1 ;;
        *) bad "HTTPS: https://$DOMAIN does not answer" "Check:  sudo bash $SRC/set-domain.sh --check"; problems=1 ;;
      esac
    fi

    if is_connected; then good "Portal connected: yes${LAST_CONTACT:+ (last contact $LAST_CONTACT)}"
    else note "Portal connected: no. Choose 2 to make a key."; fi

    if ! platform_has webhook; then note "Last webhook: this version has none"
    elif ! out="$(platform webhook deliveries 2>/dev/null)"; then bad "Last webhook: the platform does not answer" "Restart it:  sudo systemctl restart dashboard"; problems=1
    else
      out="$(awk 'NR == 1 {sub("http=", "", $5); print $2, $3, $5}' <<<"$out")"        # its error text is left out: it can hold an address
      case "$out" in
        *" delivered "*) good "Last webhook: ${out%% *} was delivered (HTTP ${out##* })" ;;
        *" pending "*) note "Last webhook: ${out%% *} is waiting to be sent (HTTP ${out##* })" ;;
        *" failed "*) bad "Last webhook: ${out%% *} failed (HTTP ${out##* })" "Check that the portal is online. If it was moved, connect it again with a new key."; problems=1 ;;
        *) note "Last webhook: none yet" ;;
      esac
    fi

    if ! platform_has settings-backup; then note "Settings backup: this version has none"
    elif ! out="$(platform settings-backup status 2>/dev/null)"; then bad "Settings backup: the platform does not answer" "Restart it:  sudo systemctl restart dashboard"; problems=1
    elif [[ ! "$out" =~ \"configured\":\ *true ]]; then note "Settings backup: off. Switch it on:  sudo bash $SRC/setup.sh backup-passphrase"
    else
      if [[ "$out" =~ \"created_at\":\ *\"([-0-9]+)T([0-9]+:[0-9]+) ]]; then made="${BASH_REMATCH[1]} ${BASH_REMATCH[2]} UTC"; fi
      if [[ -n "$made" ]]; then good "Settings backup: last made $made"; else note "Settings backup: on, but none was made yet"; fi
    fi
    say ""
    if (( problems )); then say "  Something needs attention: see the lines with ✗."; else say "  Everything that was checked works."; fi
    return "$problems"
  }

  # ---------------------------------------------------------------- menu

  menu() {
    local choice=""
    cat <<'MENU'

Stream Connect
==============
  1) Install and connect   empty server: install the platform, then make the key
  2) Connect only          the platform is already installed: make the key
  3) New key               the last key expired or was lost
  4) Check                 show what works; changes nothing
  5) Help
  0) Exit

MENU
    while [[ -z "$ACTION" ]]; do
      ask choice "  Your choice: "
      case "$choice" in
        1) ACTION=install ;; 2) ACTION=connect ;; 3) ACTION=new-key ;; 4) ACTION=check ;;
        5) show_help; exit 0 ;;
        0) exit 0 ;;
        *) say "  Please type a number from 0 to 5." ;;
      esac
    done
  }

  bad_option() { printf '%s\n' "$1" >&2; exit 2; }

  while (( $# )); do
    case "$1" in
      --install|--connect|--new-key|--check)
        [[ -z "$ACTION" ]] || bad_option "Use only one of --install, --connect, --new-key and --check."
        ACTION="${1#--}" ;;
      --repo) REPO="${2:-}"; shift ;;
      --branch) BRANCH="${2:-}"; shift ;;
      --help|-h) show_help; exit 0 ;;
      --) shift; SETUP_ARGS=("$@"); break ;;
      *) bad_option "Unknown option. See --help. Never put a token or key on the command line: the script asks for it." ;;   # not repeated: it may be a secret
    esac
    (( $# == 0 )) || shift
  done
  [[ "$REPO" =~ ^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$ ]] || bad_option "--repo needs OWNER/NAME, for example someone/some-project"
  [[ "$BRANCH" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ ]] || bad_option "--branch needs the name of a branch, for example main"
  if (( ${#SETUP_ARGS[@]} )) && [[ "$ACTION" != install ]]; then bad_option "Options after -- are only for --install."; fi

  trap cleanup EXIT
  trap 'unexpected $LINENO' ERR
  trap stopped INT TERM HUP

  need_root
  need_ubuntu
  if [[ "$ACTION" != check ]]; then need_terminal; fi
  [[ -n "$ACTION" ]] || menu
  if [[ "$ACTION" == check ]]; then
    if check; then exit 0; else exit 1; fi
  fi
  only_one

  local state; state="$(platform_state)"
  case "$ACTION:$state" in
    install:installed) note "The platform is already installed on this server. Going on with the connection."; ACTION=connect ;;
    install:*) install_platform ;;
    *:none) fail "The streaming platform is not installed on this server. Nothing was changed." \
              "on an empty server, run the command again and choose 1 (Install and connect)." ;;
    *:unfinished) fail "The platform's setup has not finished on this server. Nothing was changed." \
                    "run the command again and choose 1. It continues where it stopped." ;;
  esac
  connect
}

# Everything runs from this one line, so an incomplete download runs nothing.
{ stream_connect "$@"; exit; }
