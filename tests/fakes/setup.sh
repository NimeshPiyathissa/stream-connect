#!/usr/bin/env bash
# A pretend platform setup: the same options, questions and messages that connect.sh meets, and none of the real work.
set -Eeuo pipefail
source "$SC_FAKES/common.sh"

if [[ "${1:-}" == connect-code ]]; then
  [[ -z "$(setting key-error "")" ]] || { setting key-error ""; exit 1; }
  printf '\n  Connection code (copy all of it):\n\n  %s\n\n' "$("$SC_ROOT/home/dashboard/venv/bin/python" -m app.cli connect-code)"
  exit 0
fi

token=""
while (( $# )); do
  case "$1" in
    --github-token-file)
      stat -c '%a' "$2" "$(dirname "$2")" >"$SC_STATE/token-file"
      token="$(cat "$2")"; shift ;;
  esac
  shift
done
if [[ -n "$token" ]]; then
  [[ "$token" == "$(cat "$SC_STATE/good-token")" ]] || exit 1
  mkdir -p "$SC_ROOT/etc/zoom-stream"
  ( umask 077; printf '%s' "$token" >"$SC_ROOT/etc/zoom-stream/github.token" )
fi
[[ -t 0 && -t 1 ]] || echo "setup has no terminal" >>"$SC_STATE/danger"
read -r -p "Setup asks: the name for this server? " name
mkdir -p "$SC_ROOT/etc/zoom-stream/installer"
echo program >"$SC_ROOT/etc/zoom-stream/installer/setup.done"
if [[ "$(setting setup works)" == stops ]]; then echo "Setup stopped at step 5/9"; exit 1; fi
bash "$SC_FAKES/make-platform.sh" new
printf 'program\ninstall\nbackup\n' >"$SC_ROOT/etc/zoom-stream/installer/setup.done"
echo "Setup finished for $name"
bash "$0" connect-code
