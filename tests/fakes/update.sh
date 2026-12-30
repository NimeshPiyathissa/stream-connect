#!/usr/bin/env bash
# A pretend platform updater.
set -Eeuo pipefail
source "$SC_FAKES/common.sh"
trap 'echo interrupted >>"$SC_STATE/danger"; exit 1' INT
read -r -p "Updater asks: update now? " reply
[[ "$reply" == y ]] || { echo "Cancelled - nothing was changed."; exit 0; }
if [[ "$(setting update works)" == fails ]]; then echo "Update failed, rolled back"; exit 1; fi
bash "$SC_FAKES/make-platform.sh" new
printf 'v9.0.0' >"$SC_STATE/version"
