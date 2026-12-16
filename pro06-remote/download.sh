#!/usr/bin/env bash
set -euo pipefail

url=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте ART_PASSWORD}"
jar=junit/junit/4.13.2/junit-4.13.2.jar
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for n in 1 2; do
  curl -fsS -u "$auth" -o "$tmp/$n.jar" \
    -w "GET $n   HTTP %{http_code}   %{size_download} bytes   %{time_total} s\n" \
    "${url%/}/maven-central/$jar"
done
cmp "$tmp/1.jar" "$tmp/2.jar"
unzip -tq "$tmp/1.jar"
shasum -a 256 < "$tmp/1.jar"
curl -fsS -u "$auth" "${url%/}/api/storage/maven-central-cache/$jar" |
  jq '{repo, path, size, sha256: .checksums.sha256}'
