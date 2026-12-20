#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/tools/scripts" "$scratch/infra"
cp tools/scripts/deploy-couple-onprem.sh "$scratch/tools/scripts/"
printf 'test-password' > "$scratch/infra/migration-password"
cp infra/compose.onprem.yaml "$scratch/infra/"
touch "$scratch/infra/backend.env" "$scratch/infra/migration.env" "$scratch/infra/service-password"
# Validate the Docker Desktop group and reuse of the existing database volume.
docker compose -f "$scratch/infra/compose.onprem.yaml" config --format json |
  jq -e '.name == "couple" and
    ([.services | to_entries[] | select(.value.profiles == null) | .key] | sort) == ["admin-api", "postgres", "user-api"] and
    .volumes["couple-data"].external == true and .volumes["couple-data"].name == "couple-onprem_couple-data"' > /dev/null
export LOG="$scratch/log" TEST_STATE="$scratch/state"
export IMAGE="ghcr.io/meonjal/29th-team-meonjaldan-couple-user-api@sha256:$(printf '%064d' 1)"
export GITHUB_ACTOR=test GHCR_TOKEN=test
export PREVIOUS='' MIGRATION_FAIL=false START_FAIL=false WRONG_SERVICE=false MOCK_SERVICE=user-api

docker() {
  printf '%s\n' "$*" >> "$LOG"
  case "$*" in
    'context inspect '*) echo unix:///test/docker.sock ;;
    *' login '*)
      # An absent auth entry lets Docker auto-select the macOS keychain helper.
      [[ "$1" == --config ]]
      jq -e '.auths | has("ghcr.io")' "$2/config.json" > /dev/null || return 1
      cat > /dev/null ;;
    *' pull '*) ;;
    *' ps --all --quiet user-api'|*' ps --all --quiet admin-api') printf '%s' "$PREVIOUS" ;;
    *' inspect --format '*) echo sha256:previous ;;
    *' image tag '*) ;;
    *' run --rm -T --no-deps migrate')
      [[ "$(cat)" == test-password ]]
      [[ "$MIGRATION_FAIL" == false ]] ;;
    *' up '*)
      case "$SERVICE" in user-api) selected=$USER_API_IMAGE ;; admin-api) selected=$ADMIN_API_IMAGE ;; esac
      printf 'selected-image=%s\n' "$selected" >> "$LOG"
      if [[ "$START_FAIL" == true && ! -f "$TEST_STATE" ]]; then
        touch "$TEST_STATE"
        return 1
      fi ;;
    *' rm -sf user-api'|*' rm -sf admin-api') ;;
    *) echo "Unexpected Docker invocation: $*" >&2; return 1 ;;
  esac
}
curl() {
  while (($#)); do
    if [[ "$1" == -D ]]; then
      if [[ "$WRONG_SERVICE" == true ]]; then
        printf 'X-Couple-Service: admin-api\r\n' > "$2"
      else
        printf 'X-Couple-Service: %s\r\n' "$MOCK_SERVICE" > "$2"
      fi
      shift
    fi
    shift
  done
  echo '{"status":"ok","revision":"test-revision"}'
}
export -f docker curl
run() { bash "$scratch/tools/scripts/deploy-couple-onprem.sh"; }
reset() { : > "$LOG"; rm -f "$TEST_STATE"; }
reset
run
[[ -s "$scratch/infra/user-api.image" ]]
! test -d "$scratch/infra/.deploy-lock"
grep -q -- '--wait-timeout 90 user-api$' "$LOG"
grep -q '^USER_API_IMAGE=ghcr.io/' "$scratch/infra/.env"
reset
IMAGE=${IMAGE/user-api/admin-api} MOCK_SERVICE=admin-api run
grep -q -- '--wait-timeout 90 admin-api$' "$LOG"
[[ -s "$scratch/infra/admin-api.image" ]]
[[ $(grep -c '_API_IMAGE=' "$scratch/infra/.env") == 2 ]]
reset
if MIGRATION_FAIL=true run; then exit 1; fi
! grep -q ' up ' "$LOG"
reset
if PREVIOUS=old START_FAIL=true run; then exit 1; fi
grep -q 'image tag sha256:previous couple-user-api-rollback:previous' "$LOG"
[[ $(grep -c ' up ' "$LOG") == 2 ]]
grep -q '^selected-image=couple-user-api-rollback:previous$' "$LOG"
reset
if START_FAIL=true run; then exit 1; fi
grep -q ' rm -sf user-api' "$LOG"
reset
if WRONG_SERVICE=true run; then exit 1; fi
reset
if IMAGE=ghcr.io/another/project-user-api@sha256:$(printf '%064d' 1) run; then exit 1; fi
[[ ! -s "$LOG" ]]
mkdir "$scratch/infra/.deploy-lock"
if run; then exit 1; fi
[[ ! -s "$LOG" ]]
echo 'Couple deployment: success, migration failure, rollback, first failure, service identity, image allowlist and concurrent deployment checks passed.'
