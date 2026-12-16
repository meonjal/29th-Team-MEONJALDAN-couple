#!/usr/bin/env bash
set -euo pipefail
umask 077
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
: "${IMAGE:?Set an immutable Couple image reference}"
: "${GITHUB_ACTOR:?Set the GHCR username}"
: "${GHCR_TOKEN:?Set a short-lived GHCR token}"
[[ "$IMAGE" =~ ^ghcr\.io/meonjal/29th-team-meonjaldan-couple-(user-api|admin-api)@sha256:[a-f0-9]{64}$ ]] || exit 65
export SERVICE="${BASH_REMATCH[1]}"
case "$SERVICE" in
  user-api) export API_PORT=8083 ;;
  admin-api) export API_PORT=8084 ;;
esac
export IMAGE
cd "$(dirname "$0")/../../infra"
# Serialize both API deployments, including invocations outside GitHub Actions.
lock=.deploy-lock
if ! mkdir "$lock" 2>/dev/null; then
  echo 'Another Couple deployment is running. Check .deploy-lock if a process was killed.' >&2
  exit 75
fi
scratch=$(mktemp -d)
cleanup() { rm -rf -- "$scratch"; rmdir "$lock"; }
trap cleanup EXIT
docker_host=$(docker context inspect desktop-linux --format '{{.Endpoints.docker.Host}}')
docker_cli=(docker --context desktop-linux)
pull_cli=(docker --config "$scratch" --host "$docker_host")
# Prevent Docker from auto-selecting the macOS keychain in a background runner.
printf '{"auths":{"ghcr.io":{}}}\n' > "$scratch/config.json"
printf '%s' "$GHCR_TOKEN" | "${pull_cli[@]}" login ghcr.io -u "$GITHUB_ACTOR" --password-stdin
unset GHCR_TOKEN
"${pull_cli[@]}" pull "$IMAGE"
compose=("${docker_cli[@]}" compose -f compose.onprem.yaml)
set_image() {
  export IMAGE="$1"
  case "$SERVICE" in
    user-api) export USER_API_IMAGE="$IMAGE" ;;
    admin-api) export ADMIN_API_IMAGE="$IMAGE" ;;
  esac
}
set_image "$IMAGE"
previous_container=$("${compose[@]}" ps --all --quiet "$SERVICE")
previous_image=''
if [[ -n "$previous_container" ]]; then
  previous_id=$("${docker_cli[@]}" inspect --format '{{.Image}}' "$previous_container")
  previous_image="couple-$SERVICE-rollback:previous"
  "${docker_cli[@]}" image tag "$previous_id" "$previous_image"
fi
# Migrations run before replacement; their history is checked by the image runner.
"${compose[@]}" run --rm -T --no-deps migrate < migration-password
verify() {
  curl -fsS --max-time 10 -D "$scratch/headers" "http://127.0.0.1:$API_PORT/api/ready" |
    jq -e '.status == "ok"' > /dev/null || return 1
  tr -d '\r' < "$scratch/headers" | grep -Fxi "X-Couple-Service: $SERVICE" > /dev/null || return 1
  curl -fsS --max-time 10 "http://127.0.0.1:$API_PORT/api/test" |
    jq -e '.status == "ok" and (.revision | length > 0)'
}
start() {
  "${compose[@]}" up -d --no-deps --no-build --pull never --force-recreate --wait --wait-timeout 90 "$SERVICE"
}
if start && verify; then
  printf '%s\n' "$IMAGE" > "$SERVICE.image"
  # Persist both image references so the whole Docker Desktop group can be started together.
  for service in user-api admin-api; do
    if [[ -s "$service.image" ]]; then
      case "$service" in user-api) key=USER_API_IMAGE ;; admin-api) key=ADMIN_API_IMAGE ;; esac
      printf '%s=%s\n' "$key" "$(cat "$service.image")"
    fi
  done > "$scratch/compose.env"
  mv "$scratch/compose.env" .env
  printf 'Deployed %s on 127.0.0.1:%s\n' "$SERVICE" "$API_PORT"
  exit 0
fi
if [[ -n "$previous_image" ]]; then
  set_image "$previous_image"
  echo 'Deployment failed; restoring the previous API image. Database changes remain applied.' >&2
  start && verify || echo 'Rollback health check failed; inspect Docker Desktop.' >&2
else
  "${compose[@]}" rm -sf "$SERVICE"
fi
exit 1
