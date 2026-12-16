#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
base="myapp-local/myapp"

latest=$(curl -fsS -u "$auth" "${ART_URL%/}/api/storage/$base/" |
  jq -r '[.children[] | select(.folder == true) | .uri
          | select(test("^/[0-9]+\\.[0-9]+\\.[0-9]+\\z")) | ltrimstr("/")]
         | sort_by(split(".") | map(tonumber)) | .[]' | tail -n 1)
if [[ -z $latest ]]; then
  echo "В $base нет версий для деплоя" >&2
  exit 1
fi
echo "Последняя версия: $latest"

tmp=$(mktemp -d .deploy.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
path="$base/$latest/myapp-$latest.tar.gz"
curl -fsS -u "$auth" -o "$tmp/app.tar.gz" "${ART_URL%/}/$path"
sha=$(curl -fsS -u "$auth" "${ART_URL%/}/api/storage/$path" | jq -er .checksums.sha256)
if [[ $(shasum -a 256 "$tmp/app.tar.gz" | cut -d' ' -f1) != "$sha" ]]; then
  echo "Ошибка: SHA-256 архива не совпадает с данными Artifactory" >&2
  exit 1
fi

# Проверяем архив во временном каталоге до замены предыдущей версии.
mkdir "$tmp/app"
tar -xzf "$tmp/app.tar.gz" -C "$tmp/app" ./main.py ./VERSION
for file in "$tmp/app/main.py" "$tmp/app/VERSION"; do
  if [[ ! -f $file || -L $file ]]; then
    echo "В архиве отсутствует обычный файл ${file##*/}" >&2
    exit 1
  fi
done
if [[ $(cat "$tmp/app/VERSION") != "$latest" ]]; then
  echo "Версия в архиве не совпадает с $latest" >&2
  exit 1
fi
rm -rf deploy
mv "$tmp/app" deploy
echo "Развёрнута версия: $(cat deploy/VERSION)"
