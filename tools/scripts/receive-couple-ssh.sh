#!/bin/bash
set -euo pipefail
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin
case "${SSH_ORIGINAL_COMMAND:-}" in
  couple-check-v1) echo couple-receiver-v1; exit 0 ;;
  couple-deploy-v1) ;;
  *) exit 64 ;;
esac

IFS= read -r IMAGE
IFS= read -r actor
IFS= read -r token
[[ "$IMAGE" =~ ^ghcr\.io/meonjal/29th-team-meonjaldan-couple-(user-api|admin-api)@sha256:[a-f0-9]{64}$ ]] || exit 65
export SERVICE="${BASH_REMATCH[1]}"
case "$SERVICE" in
  user-api) export API_PORT=8081 ;;
  admin-api) export API_PORT=8082 ;;
esac
[[ "$actor" =~ ^[a-zA-Z0-9_-]+$ && -n "$token" ]] || exit 65
exec </dev/null
cd "$(dirname "$0")/../../infra"
export IMAGE
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
printf '%s' "$token" | docker --config "$scratch" login ghcr.io -u "$actor" --password-stdin
unset token
docker --config "$scratch" pull "$IMAGE"
docker compose -f compose.deploy.yaml run --rm -T --no-deps migrate < migration-password
docker compose -f compose.deploy.yaml up -d --no-deps --wait --wait-timeout 90 backend
