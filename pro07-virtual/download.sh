#!/usr/bin/env bash
set -euo pipefail

url=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте ART_PASSWORD}"
jar=junit/junit/4.13.2/junit-4.13.2.jar
file=$(mktemp)
trap 'rm -f "$file"' EXIT
code=$(curl -sS -u "$auth" -o "$file" -w '%{http_code}' "${url%/}/myapp-all/$jar")
echo "GET myapp-all/$jar   HTTP $code"
[[ $code == 200 ]]
shasum -a 256 < "$file"
cache=$(curl -fsS -u "$auth" "${url%/}/api/storage/maven-central-cache/$jar" | jq -er .checksums.sha256)
[[ $(shasum -a 256 < "$file" | cut -d' ' -f1) == "$cache" ]]
echo "SHA-256 совпадает с кэшем maven-central"
