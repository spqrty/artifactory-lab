#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p results

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
base=${ART_URL%/}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
repo=myapp-local/myapp
v0=myapp-1.0.0.tar.gz
v1=myapp-1.0.1.tar.gz

sha256() {
  shasum -a 256 "$1" | cut -d' ' -f1
}

first() {
  curl -fsS -u "$auth" "$base/api/repositories" | tee results/task05.txt
  jq -e 'any(.[]; .key == "myapp-local" and .type == "LOCAL" and
    (.packageType | ascii_downcase) == "generic")' results/task05.txt >/dev/null

  tar -czf "task06-build-app/$v0" -C task06-build-app/myapp .
  tar -tzf "task06-build-app/$v0" | tee results/task06.txt
  cp "task06-build-app/$v0" task07-upload/
  bash task07-upload/upload.sh | tee results/task07.txt
  [[ $(jq -er .checksums.sha256 results/task07.txt) == "$(sha256 "task07-upload/$v0")" ]]
}

release() {
  mkdir -p task09-download
  local file="task09-download/$v0" url="$base/$repo/1.0.0/$v0"
  curl -fsS -u "$auth" -o "$file" "$url"
  ls -la "$file" | tee results/task09.txt

  local remote before changed restored
  remote=$(curl -fsS -u "$auth" "$base/api/storage/$repo/1.0.0/$v0" | jq -er .checksums.sha256)
  before=$(sha256 "$file")
  echo 'кусок мусора' >> "$file"
  changed=$(sha256 "$file")
  curl -fsS -u "$auth" -o "$file" "$url"
  restored=$(sha256 "$file")
  printf 'Скачанный файл      %s\nStorage API         %s\nПосле изменения     %s\nПовторная загрузка  %s\n' \
    "$before" "$remote" "$changed" "$restored" | tee results/task10.txt
  [[ $before == "$remote" && $changed != "$remote" && $restored == "$remote" ]]

  tar -czf "task11-new-version/$v1" -C task11-new-version/myapp .
  curl -fsS -u "$auth" -T "task11-new-version/$v1" "$base/$repo/1.0.1/$v1" | tee results/task11.txt
  local new
  new=$(jq -er .checksums.sha256 results/task11.txt)
  [[ $new == "$(sha256 "task11-new-version/$v1")" && $new != "$remote" ]]
  curl -fsS -u "$auth" "$base/api/storage/$repo/" \
    | jq -e '[.children[].uri] | contains(["/1.0.0", "/1.0.1"])' >/dev/null
}

search() {
  local query="$1" code body
  body=$(mktemp)
  code=$(curl -sS -u "$auth" -H 'Content-Type: text/plain' --data-binary "@$query" \
    -o "$body" -w '%{http_code}' "$base/api/search/aql")
  cat "$query"
  echo "HTTP $code"
  cat "$body"
  echo
  if [[ $code == 200 ]]; then
    jq -e "$2" "$body" >/dev/null
  else
    # В некоторых выпусках OSS поиск недоступен. Сохраняем исходный ответ.
    grep -Eiq 'Artifactory Pro|license|not supported.*(edition|OSS)' "$body"
  fi
  rm -f "$body"
}

checks() {
  curl -fsS -u "$auth" "$base/api/storage/$repo/1.0.0/$v0" | tee results/task12.txt
  bash task13-pipe/info.sh | tee results/task13.txt
  [[ $(cat results/task13.txt) == "$(jq -er .checksums.sha256 results/task12.txt)" ]]

  cp "task11-new-version/$v1" task14-checksum/
  local saved
  bash task14-checksum/checked-upload.sh | tee results/task14.txt
  bash task14-checksum/checked-upload.sh 0000 | tee -a results/task14.txt
  saved=$(curl -fsS -u "$auth" "$base/api/storage/$repo/1.0.1-checked/$v1" | jq -er .checksums.sha256)
  echo "SHA-256 после двух запросов  $saved" | tee -a results/task14.txt

  search task15-aql/all.aql '.results | length >= 2' | tee results/task15.txt
  search task15-aql/version.aql '.results | length == 1 and
    .[0].path == "myapp/1.0.0" and .[0].name == "myapp-1.0.0.tar.gz"' | tee -a results/task15.txt
  [[ $(grep '^HTTP-код:' results/task14.txt | cut -d' ' -f2) == $'201\n409' ]]
  [[ $saved == "$(sha256 "task14-checksum/$v1")" ]]
}

case "${1:-}" in
  first) first ;;
  release) release ;;
  checks) checks ;;
  second) release; checks ;;
  *) echo "Использование: bash basic.sh first|release|checks|second" >&2; exit 2 ;;
esac
