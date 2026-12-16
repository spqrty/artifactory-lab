#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p results
if [[ ! -e .env && -z ${POSTGRES_PASSWORD:-} ]]; then
  (umask 077; printf 'POSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env)
fi
if [[ ! -e keys/master.key ]]; then
  (umask 077; mkdir -p keys; openssl rand -hex 32 > keys/master.key)
  # Контейнер читает ключ от своего пользователя. Доступ к каталогу только у владельца.
  chmod 700 keys
  chmod 444 keys/master.key
fi
docker version
docker compose up -d --wait --wait-timeout 660
docker compose ps | tee results/task01.txt
check() {
  local url=http://localhost:8082
  curl -fsS -w '\nHealth HTTP %{http_code}\n' "$url/router/api/v1/system/health"
  curl -fsS -o /dev/null -w 'UI HTTP %{http_code}\n' "$url/ui/"
  curl -fsS --retry 20 --retry-delay 3 --retry-all-errors \
    http://localhost:8081/artifactory/api/system/ping
  echo
}
check | tee results/task02.txt
