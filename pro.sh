#!/usr/bin/env bash
# Этапы рассчитаны на отдельный учебный стенд после basic.sh.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p results
url=${ART_URL:-http://localhost:8081/artifactory}
url=${url%/}
admin="${ART_USER:-admin}:${ART_PASSWORD:?Задайте ART_PASSWORD}"
app=pro02-publish/myapp
publish=pro02-publish/publish.sh
deploy=pro03-deploy/deploy.sh

prepare() {
  printf '%s\n' "$1" > "$app/VERSION"
  printf "print('hello from myapp v%s')\n" "$1" > "$app/main.py"
}

negative() {
  local status=0
  "$@" 2>&1 || status=$?
  echo "Код выхода $status"
  [[ "$status" == 1 ]]
}

pro01() {
  # Папку теста контрольной суммы из task14 убираем отдельно.
  curl -fsS -u "$admin" -X DELETE -o /dev/null "$url/myapp-local/myapp/1.0.1-checked/"
  for version in 1.0.2 1.0.3 1.0.4; do
    prepare "$version"
    "$publish" "$version"
  done
  pro01-cleanup/cleanup.sh
  curl -fsS -u "$admin" "$url/api/storage/myapp-local/myapp/" |
    jq -e '[.children[].uri] | sort | if . == ["/1.0.3","/1.0.4"] then . else error("Проверьте список версий") end'
}

pro02() {
  prepare 1.1.0
  "$publish" 1.1.0
  echo "Неверный пароль"
  ART_PASSWORD=$(openssl rand -hex 12) negative "$publish" 1.1.0
}

pro03() {
  "$deploy"
  [[ $(cat pro03-deploy/deploy/VERSION) == 1.1.0 ]]
  prepare 1.1.1
  "$publish" 1.1.1
  "$deploy"
  [[ $(cat pro03-deploy/deploy/VERSION) == 1.1.1 ]]
}

pro04() { pro04-permissions/check.sh; }

pro05() {
  prepare 1.2.0
  echo "Запуск без ART_PASSWORD"
  negative env -u ART_PASSWORD "$publish" 1.2.0
  echo "Запуск с ART_PASSWORD"
  "$publish" 1.2.0
  echo "curl -n"
  pro05-secrets/netrc.sh
}

pro06() { pro06-remote/download.sh; }
pro07() { pro07-virtual/download.sh; }
pro08() { pro08-promotion/promote.sh pro02-publish/myapp-1.2.0.tar.gz; }

pro09() {
  prepare 1.3.0
  pro09-pipeline/pipeline.sh 1.3.0
  negative pro09-pipeline/pipeline.sh 9.9.9
  [[ $(cat pro03-deploy/deploy/VERSION) == 1.3.0 ]]
}

if [[ $# == 0 ]]; then
  echo "Укажите номера этапов, например bash pro.sh 01 02 03" >&2
  exit 2
fi
for stage in "$@"; do
  [[ $stage =~ ^0[1-9]$ ]] || exit 2
  "pro$stage" | tee "results/pro$stage.txt"
done
