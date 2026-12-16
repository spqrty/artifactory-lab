#!/usr/bin/env bash
set -euo pipefail

ART_URL=${ART_URL:-http://localhost:8081/artifactory}
auth="${ART_USER:-admin}:${ART_PASSWORD:?Задайте переменную ART_PASSWORD}"
keep=2

# Исключаем файлы и служебные папки вроде 1.0.1-checked.
versions() {
  curl -fsS -u "$auth" "${ART_URL%/}/api/storage/myapp-local/myapp/" |
    jq -r '[.children[] | select(.folder == true) | .uri
            | select(test("^/[0-9]+\\.[0-9]+\\.[0-9]+\\z")) | ltrimstr("/")]
           | sort_by(split(".") | map(tonumber)) | .[]'
}

all=$(versions)
count=$(awk 'NF { n++ } END { print n+0 }' <<< "$all")
echo "Найдено версий: $count, оставляем последние $keep"
if (( count > keep )); then
  head -n "$((count - keep))" <<< "$all" | while read -r version; do
    curl -fsS -u "$auth" -X DELETE -o /dev/null \
      "${ART_URL%/}/myapp-local/myapp/$version/"
    echo "Удалено: $version"
  done
fi
echo "Остались версии:"
versions
