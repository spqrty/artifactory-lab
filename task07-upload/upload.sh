#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
PASSWORD=${ART_PASSWORD:?Задайте переменную ART_PASSWORD}
VERSION=1.0.0
FILE="myapp-$VERSION.tar.gz"

curl -fsS -u "${ART_USER:-admin}:$PASSWORD" -T "$FILE" \
  "${ART_URL%/}/myapp-local/myapp/$VERSION/$FILE"
