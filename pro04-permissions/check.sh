#!/usr/bin/env bash
set -euo pipefail

base=${ART_URL:-http://localhost:8081/artifactory}
url="${base%/}/myapp-local/developer-test"
admin="${ART_USER:-admin}:${ART_PASSWORD:?Задайте ART_PASSWORD}"
dev="developer:${DEV_PASSWORD:?Задайте DEV_PASSWORD}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
echo test > "$tmp/test.txt"
upload=$(curl -sS -u "$dev" -T "$tmp/test.txt" -o /dev/null -w '%{http_code}' "$url/test.txt")
echo "developer PUT test.txt      HTTP $upload"
[[ "$upload" == 201 ]]
read_code=$(curl -sS -u "$dev" -o "$tmp/read.txt" -w '%{http_code}' "$url/test.txt")
echo "developer GET test.txt      HTTP $read_code"
delete=$(curl -sS -u "$dev" -X DELETE -o /dev/null -w '%{http_code}' "$url/test.txt")
echo "developer DELETE test.txt   HTTP $delete"
clean=$(curl -sS -u "$admin" -X DELETE -o /dev/null -w '%{http_code}' "$url/")
echo "admin DELETE developer-test HTTP $clean"
[[ "$read_code" == 200 && "$delete" == 403 && "$clean" == 204 ]]
cmp "$tmp/read.txt" "$tmp/test.txt"
