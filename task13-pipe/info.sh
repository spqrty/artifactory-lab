#!/usr/bin/env bash
set -euo pipefail

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
PASSWORD=${ART_PASSWORD:?Задайте переменную ART_PASSWORD}

curl -fsS -u "${ART_USER:-admin}:$PASSWORD" \
  "${ART_URL%/}/api/storage/myapp-local/myapp/1.0.0/myapp-1.0.0.tar.gz" \
  | jq -M . | grep '"sha256"' | cut -d'"' -f4 | sort -u
