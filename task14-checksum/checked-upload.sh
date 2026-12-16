#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
PASSWORD=${ART_PASSWORD:?Задайте переменную ART_PASSWORD}
FILE=myapp-1.0.1.tar.gz
# Для отрицательной проверки передаём 0000 первым аргументом.
SUM=${1:-$(shasum -a 256 "$FILE" | cut -d' ' -f1)}

curl -sS -u "${ART_USER:-admin}:$PASSWORD" \
  -H "X-Checksum-Sha256: $SUM" -T "$FILE" \
  -w '\nHTTP-код: %{http_code}\n' \
  "${ART_URL%/}/myapp-local/myapp/1.0.1-checked/$FILE"
