#!/usr/bin/env bash
# Fails when something that must not be public is in this repository:  bash tests/public-safety.sh [FOLDER]
#
# - keys, tokens, passwords, private key files, e-mail addresses, server addresses (IP addresses and unknown domains)
# - private words (client and brand names, your domains). They cannot be listed here, because this file is public. Put them,
#   one per line, in tests/private-words.txt (ignored by git) or in the GitHub Actions secret STREAM_CONNECT_PRIVATE_WORDS.
# - code of the private platform: its function names always, and copied lines when PLATFORM_DIR points to its folder.
#
# A finding shows the file and line number only, so that the secret is not repeated in a public log.
set -Eeuo pipefail
cd "${1:-$(dirname "${BASH_SOURCE[0]}")/..}"

BAD=0
found() { printf 'NOT PUBLIC: %s\n' "$1" >&2; BAD=1; }

mapfile -t FILES < <(find . -type f -not -path './.git/*' -not -path '*/__pycache__/*' -not -path './tests/private-words.txt' | sort)
(( ${#FILES[@]} )) || { echo "No files found." >&2; exit 1; }

# refuse WHAT PATTERN [ALLOWED] - every match of PATTERN that is not completely matched by ALLOWED
refuse() {
  local hit
  while IFS= read -r hit; do
    if [[ -n "${3:-}" ]] && grep -qiE "^($3)$" <<<"${hit#*:*:}"; then continue; fi
    found "$1 in $(cut -d: -f1,2 <<<"$hit")"
  done < <(grep -HnoIE -e "$2" -- "${FILES[@]}" || true)
}

for file in "${FILES[@]}"; do
  case "${file##*/}" in
    .env*|*.pem|*.key|*.token|*.p12|*.zsb|*.db|id_rsa*|id_ed25519*) found "a file of this kind: $file" ;;
  esac
done

refuse "a GitHub token" '(gh[a-z]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})'
refuse "a connection key" 'ZSC1\.[A-Za-z0-9_-]{16,}'
refuse "a pair code" 'ZS(-[A-Z2-9]{4}){3}' 'ZS-XXXX-XXXX-XXXX'
refuse "an API key" '(zsk_[A-Za-z0-9_-]{16,}|sk-[A-Za-z0-9_-]{20,}|AKIA[A-Z0-9]{16}|AIza[A-Za-z0-9_-]{30,})'
refuse "a private key" 'BEGIN [A-Z ]*PRIVATE KEY'
refuse "a password" "(password|passphrase|passwd|secret|api_?key)[\"']?[[:space:]]*[=:][[:space:]]*[\"']?[A-Za-z0-9+/_.-]{8,}"
refuse "an e-mail address" '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}' '.*@([a-z0-9-]+\.)*example\.com|x-access-token@github\.com'
refuse "an IP address" '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b' '127\.0\.0\.1'
refuse "an address on the internet" 'https?://[A-Za-z0-9.-]+\.[A-Za-z]{2,}' \
  'https://(github\.com|api\.github\.com|raw\.githubusercontent\.com|([a-z0-9-]+\.)*example\.com)'
refuse "a domain name" '\b([a-z0-9-]+\.)+(com|net|org|lk|io|dev|app|live|tv|cloud|online|site|xyz|me|info|co|edu|uk|au|in)\b' \
  '((api\.|raw\.)?github(usercontent)?\.com|([a-z0-9-]+\.)*example\.com|stream\.live)'
refuse "a function of the private platform" '\b(zs|su)_[a-z_]+'

words="${STREAM_CONNECT_PRIVATE_WORDS:-}"
if [[ -f tests/private-words.txt ]]; then words+=$'\n'"$(<tests/private-words.txt)"; fi
if [[ -n "${words//[[:space:]]/}" ]]; then
  while IFS= read -r word; do
    word="${word%$'\r'}"
    [[ -n "${word//[[:space:]]/}" ]] || continue
    while IFS= read -r hit; do found "a private word in $(cut -d: -f1,2 <<<"$hit")"; done < <(grep -HniIF -e "$word" -- "${FILES[@]}" | sort -u || true)
  done <<<"$words"
else echo "Note: no list of private words was given, so client and brand names were not looked for."; fi

if [[ -n "${PLATFORM_DIR:-}" ]]; then
  [[ -d "$PLATFORM_DIR" ]] || { echo "PLATFORM_DIR is not a folder." >&2; exit 1; }
  # Lines of 50 characters or more, without the space at both ends.
  long_lines() { sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//' "$@" | grep -E '^.{50,}$' | sort -u || true; }
  mapfile -t OURS < <(printf '%s\n' "${FILES[@]}" | grep -v '/LICENSE$')
  mapfile -t THEIRS < <(find "$PLATFORM_DIR" -type f \( -name '*.sh' -o -name '*.py' -o -name '*.md' -o -name '*.yml' \) \
    -not -path '*/.venv/*' -not -path '*/.git/*' -not -path '*/node_modules/*' -not -name '.env*' -not -name 'local.conf')
  copied="$(comm -12 <(long_lines "${OURS[@]}") <(long_lines "${THEIRS[@]}"))"
  if [[ -n "$copied" ]]; then found "$(wc -l <<<"$copied") line(s) copied from the private platform:"; printf '%s\n' "$copied" >&2; fi
else echo "Note: PLATFORM_DIR was not given, so copied lines were not looked for."; fi

if (( BAD )); then exit 1; fi
echo "Nothing private was found in ${#FILES[@]} files."
