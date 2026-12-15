#!/usr/bin/env bash
set -euo pipefail
image=${1:?Backend image required}
network=$(docker network create "couple-test-$$")
cleanup() {
  if [[ -n ${app:-} ]]; then docker rm -f "$app" >/dev/null; fi
  if [[ -n ${db:-} ]]; then docker rm -f "$db" >/dev/null; fi
  docker network rm "$network" >/dev/null
}
trap cleanup EXIT

password=$(openssl rand -hex 16)
url="postgresql://postgres:$password@db:5432/postgres"
db=$(docker run -d --network "$network" --network-alias db \
  -e POSTGRES_PASSWORD="$password" postgres:17-alpine)
for _ in {1..60}; do
  if docker exec "$db" pg_isready -h 127.0.0.1 -U postgres >/dev/null; then break; fi
  sleep 1
done
for _ in 1 2; do
  docker run --rm --network "$network" -e MIGRATION_DATABASE_URL="$url" "$image" node db/migrate.mjs
done
app=$(docker run -d --network "$network" -e DATABASE_URL="$url" -p 127.0.0.1::3000 "$image")
base="http://$(docker port "$app" 3000/tcp)/api"
curl -fsS --retry 15 --retry-all-errors --retry-delay 1 --max-time 5 "$base/health" | jq -e '.status == "ok"'
id=$(curl -fsS --json '{"name":"CI sample"}' "$base/samples" | jq -er '.data.id')
curl -fsS "$base/samples/$id" | jq -e --arg id "$id" '.data.id == $id and .data.name == "CI sample"'
