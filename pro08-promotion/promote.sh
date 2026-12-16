#!/usr/bin/env bash
set -euo pipefail

archive="${1:?Использование: ./promote.sh <архив myapp 1.2.0>}"
ART_URL=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
version=1.2.0
path="myapp/$version/myapp-$version.tar.gz"

if [[ $(tar -xOzf "$archive" ./VERSION) != "$version" ]]; then
  echo "В архиве ожидается версия $version" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sha=$(shasum -a 256 "$archive" | cut -d' ' -f1)
upload() {
  curl -fsS -u "$auth" -H "X-Checksum-Sha256: $sha" \
    -T "$2" "${ART_URL%/}/$1/$path" | jq -er .checksums.sha256
}

dev=$(upload myapp-dev-local "$archive")
curl -fsS -u "$auth" -o "$tmp/promo.tar.gz" "${ART_URL%/}/myapp-dev-local/$path"
local_sha=$(shasum -a 256 "$tmp/promo.tar.gz" | cut -d' ' -f1)
if [[ $sha != "$dev" || $dev != "$local_sha" ]]; then
  echo "Проверка dev не пройдена, публикация в prod отменена" >&2
  exit 1
fi

prod=$(upload myapp-prod-local "$tmp/promo.tar.gz")
printf 'dev   SHA-256: %s\nprod  SHA-256: %s\n' "$dev" "$prod"
if [[ $prod != "$dev" ]]; then
  echo "Контрольные суммы dev и prod различаются" >&2
  exit 1
fi
echo "Версия $version перенесена без пересборки"
