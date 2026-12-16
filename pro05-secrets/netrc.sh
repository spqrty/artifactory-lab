#!/usr/bin/env bash
set -euo pipefail

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
host=${ART_URL#*://}
host=${host%%[:/]*}
: "${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"

# curl -n читает $HOME/.netrc. Не затрагиваем настройки основного аккаунта.
umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"
{
  printf 'machine %s\n' "$host"
  printf 'login %s\n' "${ART_USER:-admin}"
  printf 'password '
  printf '%s' "$ART_PASSWORD" | jq -Rs .
} > "$HOME/.netrc"
chmod 600 "$HOME/.netrc"
unset ART_PASSWORD
curl -n -fsS "${ART_URL%/}/api/repositories"
