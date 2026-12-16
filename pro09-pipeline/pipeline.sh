#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

VERSION="${1:?Использование: ./pipeline.sh <версия>}"

echo "=== Этап 1: публикация $VERSION ==="
../pro02-publish/publish.sh "$VERSION"

echo "=== Этап 2: деплой ==="
../pro03-deploy/deploy.sh

echo "=== Этап 3: проверка ==="
ACTUAL=$(cat ../pro03-deploy/deploy/VERSION)
if [[ "$ACTUAL" == "$VERSION" ]]; then
  echo "В продуктиве версия $ACTUAL"
else
  echo "Ошибка: запрошена версия $VERSION, развёрнута $ACTUAL" >&2
  exit 1
fi
