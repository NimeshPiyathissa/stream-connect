# shellcheck shell=bash
# Used by all fakes. SC_STATE is the test's private folder, SC_ROOT the pretend server.

# Every fake looks at all processes it can see, as another user of the server could with 'ps'.
{ cat /proc/[0-9]*/cmdline /proc/[0-9]*/environ 2>/dev/null || true; } | tr '\0' '\n' >>"$SC_STATE/processes"
printf '%s %s\n' "$(basename "$0")" "$*" >>"$SC_STATE/calls"

setting() { cat "$SC_STATE/$1" 2>/dev/null || printf '%s' "$2"; }
