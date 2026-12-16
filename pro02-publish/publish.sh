#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${1:?Использование: ./publish.sh <версия>}"
PASSWORD="${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
ART_URL=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:$PASSWORD"

if [[ ! -f myapp/VERSION || ! -f myapp/main.py ]]; then
  echo "Ошибка публикации: нужны myapp/VERSION и myapp/main.py" >&2
  exit 1
fi
actual=$(cat myapp/VERSION)
if [[ ! $VERSION =~ ^[0-9]+\.[0-9]+\.[0-9]+$ || $actual != "$VERSION" ]]; then
  echo "Ошибка публикации: запрошена версия $VERSION, в myapp/VERSION записано $actual" >&2
  exit 1
fi

archive="myapp-$VERSION.tar.gz"
path="myapp-local/myapp/$VERSION/$archive"
tar -czf "$archive" -C myapp ./main.py ./VERSION
sha=$(shasum -a 256 "$archive" | cut -d' ' -f1)
code=$(curl -sS -u "$auth" -o /dev/null -w '%{http_code}' \
  -H "X-Checksum-Sha256: $sha" -T "$archive" "${ART_URL%/}/$path")
if [[ $code != 201 ]]; then
  echo "Ошибка публикации: HTTP $code" >&2
  exit 1
fi

downloaded=$(curl -fsS -u "$auth" "${ART_URL%/}/$path" | shasum -a 256 | cut -d' ' -f1)
if [[ $sha != "$downloaded" ]]; then
  echo "Ошибка: SHA-256 скачанного архива отличается от исходной" >&2
  exit 1
fi
echo "Опубликовано: $path (HTTP $code)"
echo "SHA-256 совпадает: $sha"
