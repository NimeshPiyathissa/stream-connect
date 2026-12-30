#!/usr/bin/env bash
# make-platform.sh new|old|ancient - puts a pretend installed platform into SC_ROOT.
set -Eeuo pipefail
etc="$SC_ROOT/etc/zoom-stream" src="$SC_ROOT/opt/zoom-stream" app="$SC_ROOT/home/dashboard"
mkdir -p "$etc/installer" "$src" "$app/app/app" "$app/venv/bin" "$SC_ROOT/usr/local/bin"
date -u +%FT%TZ >"$etc/installer/installed"
printf 'SRC_DIR=%s\nVERSION=v9.0.0\nDOMAIN=stream.example.com\nLE_STAGING=no\n' "$src" >"$etc/install.conf"
cp "$SC_FAKES/update.sh" "$src/update.sh"
printf '#!/usr/bin/env bash\nexec python3 "$SC_FAKES/app.py" "$@"\n' >"$app/venv/bin/python"
chmod 755 "$app/venv/bin/python"
case "$1" in
  new) echo '"api-key", "pair-code", "connect-code", "settings-backup", "webhook"' >"$app/app/app/cli.py"
       cp "$SC_FAKES/setup.sh" "$src/setup.sh"
       printf '#!/bin/sh\nexec bash "%s/setup.sh" "$@"\n' "$src" >"$SC_ROOT/usr/local/bin/zoom-stream"
       chmod 755 "$SC_ROOT/usr/local/bin/zoom-stream" ;;
  old) echo '"api-key", "pair-code", "webhook"' >"$app/app/app/cli.py" ;;
  ancient) echo '"set-password"' >"$app/app/app/cli.py" ;;
esac
