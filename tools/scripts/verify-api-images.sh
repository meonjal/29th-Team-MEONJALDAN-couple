#!/usr/bin/env bash
set -euo pipefail

case "$TARGET" in
  all) services=(user-api admin-api) ;;
  user-api|admin-api) services=("$TARGET") ;;
  *) exit 64 ;;
esac

for service in "${services[@]}"; do
  pnpm nx run "backend:build-$service"
  image="couple-$service:ci"
  docker build --build-arg "API_TARGET=$service" --build-arg "BUILD_REVISION=${GITHUB_SHA:-local}" -t "$image" .
  bash tools/scripts/test-backend-image.sh "$image" "$service"
  if [[ ${GITHUB_REF:-} == refs/heads/main ]]; then
    mkdir -p "verified-dist/$service"
    cp "apps/backend/dist/$service/main.js" "verified-dist/$service/"
  fi
done
