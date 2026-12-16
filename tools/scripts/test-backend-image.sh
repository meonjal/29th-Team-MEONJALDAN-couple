#!/usr/bin/env bash
set -euo pipefail
image=${1:?Backend image required}
service=${2:?API service required}
scratch=$(mktemp -d)
network=$(docker network create "couple-test-$$")
cleanup() {
  if [[ -n ${app:-} ]]; then docker rm -f "$app" >/dev/null; fi
  if [[ -n ${db:-} ]]; then docker rm -f "$db" >/dev/null; fi
  rm -rf -- "$scratch"
  docker network rm "$network" >/dev/null
}
trap cleanup EXIT

password=$(openssl rand -hex 16)
db=$(docker run -d --network "$network" --network-alias db \
  -e POSTGRES_PASSWORD="$password" postgres:17-alpine)
for _ in {1..60}; do
  if docker exec "$db" pg_isready -h 127.0.0.1 -U postgres >/dev/null; then break; fi
  sleep 1
done
connection=(--network "$network" -e PGHOST=db -e PGUSER=postgres -e PGDATABASE=postgres)
run_migration() {
  printf '%s' "$password" | docker run --rm -i "${connection[@]}" "$image" node db/migrate.mjs
}
run_migration
run_migration | grep -Fx 'Database migrations applied: 0'

# 비밀번호는 격리된 임시 디렉토리에 두고 컨테이너에 파일 하나만 마운트한다.
printf '%s' "$password" > "$scratch/service-password"
chmod 444 "$scratch/service-password"
app=$(docker run -d "${connection[@]}" -v "$scratch/service-password:/run/secrets/service_password:ro" \
  -e PGPASSWORD_FILE=/run/secrets/service_password -e ENABLE_SAMPLE_API=true -p 127.0.0.1::3000 "$image")
base="http://$(docker port "$app" 3000/tcp)/api"
curl -fsS --retry 15 --retry-all-errors --retry-delay 1 --max-time 5 "$base/ready" | jq -e '.status == "ok"'
curl -fsS -D "$scratch/headers" "$base/test" | jq -e --arg revision "${GITHUB_SHA:-local}" '.status == "ok" and .revision == $revision'
tr -d '\r' < "$scratch/headers" | grep -Fxi "X-Couple-Service: $service"
[[ $(curl -sS -o /dev/null -w '%{http_code}' --json '{"name":"CI sample"}' "$base/samples") == 404 ]]

# 손상된 이력은 테스트용 DB에서만 재현한다.
docker exec "$db" psql -U postgres -c "UPDATE drizzle.__drizzle_migrations SET hash = 'invalid'"
if output=$(run_migration 2>&1); then exit 1; fi
grep -F 'Database history differs' <<< "$output"
