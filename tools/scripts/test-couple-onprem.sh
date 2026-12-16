#!/usr/bin/env bash
set -euo pipefail
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir -p "$scratch/tools/scripts" "$scratch/infra"
cp tools/scripts/deploy-couple-onprem.sh "$scratch/tools/scripts/"
printf 'test-password' > "$scratch/infra/migration-password"
export LOG="$scratch/log" TEST_STATE="$scratch/state"
export IMAGE="ghcr.io/meonjal/29th-team-meonjaldan-couple-user-api@sha256:$(printf '%064d' 1)"
export GITHUB_ACTOR=test GHCR_TOKEN=test
export PREVIOUS='' MIGRATION_FAIL=false START_FAIL=false WRONG_SERVICE=false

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
    *' ps --all --quiet backend') printf '%s' "$PREVIOUS" ;;
    *' inspect --format '*) echo sha256:previous ;;
    *' image tag '*) ;;
    *' run --rm -T --no-deps migrate')
      [[ "$(cat)" == test-password ]]
      [[ "$MIGRATION_FAIL" == false ]] ;;
    *' up '*)
      if [[ "$START_FAIL" == true && ! -f "$TEST_STATE" ]]; then
        touch "$TEST_STATE"
        return 1
      fi ;;
    *' rm -sf backend') ;;
    *) echo "Unexpected Docker invocation: $*" >&2; return 1 ;;
  esac
}
curl() {
  while (($#)); do
    if [[ "$1" == -D ]]; then
      if [[ "$WRONG_SERVICE" == true ]]; then
        printf 'X-Couple-Service: admin-api\r\n' > "$2"
      else
        printf 'X-Couple-Service: user-api\r\n' > "$2"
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
reset
if MIGRATION_FAIL=true run; then exit 1; fi
! grep -q ' up ' "$LOG"
reset
if PREVIOUS=old START_FAIL=true run; then exit 1; fi
grep -q 'image tag sha256:previous couple-user-api-rollback:previous' "$LOG"
[[ $(grep -c ' up ' "$LOG") == 2 ]]
reset
if START_FAIL=true run; then exit 1; fi
grep -q ' rm -sf backend' "$LOG"
reset
if WRONG_SERVICE=true run; then exit 1; fi
reset
if IMAGE=ghcr.io/another/project-user-api@sha256:$(printf '%064d' 1) run; then exit 1; fi
[[ ! -s "$LOG" ]]
mkdir "$scratch/infra/.deploy-lock"
if run; then exit 1; fi
[[ ! -s "$LOG" ]]
echo 'Couple deployment: success, migration failure, rollback, first failure, service identity, image allowlist and concurrent deployment checks passed.'
