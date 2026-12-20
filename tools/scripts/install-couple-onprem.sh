#!/usr/bin/env bash
set -euo pipefail
umask 077
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
root=$(cd "$(dirname "$0")/../.." && pwd -P)
install_dir="$HOME/.local/share/couple-onprem"
state_dir="$HOME/.config/couple-onprem"
mkdir -p "$install_dir/infra" "$install_dir/tools/scripts" "$state_dir"
chmod 700 "$install_dir" "$state_dir" "$install_dir/infra"
for secret in migration-password service-password; do
  if [[ ! -s "$state_dir/$secret" ]]; then
    if docker --context desktop-linux volume inspect couple-onprem_couple-data > /dev/null 2>&1; then
      echo "Existing Couple data found. Restore $state_dir/$secret before installing." >&2
      exit 1
    fi
    openssl rand -hex 32 > "$state_dir/$secret"
    chmod 600 "$state_dir/$secret"
  fi
done
# The node user must be able to read the mounted file. Parent directories stay private.
if [[ -f "$install_dir/infra/service-password" ]]; then chmod u+w "$install_dir/infra/service-password"; fi
cp "$state_dir/service-password" "$install_dir/infra/service-password"
chmod 444 "$install_dir/infra/service-password"
cp "$state_dir/migration-password" "$install_dir/infra/migration-password"
chmod 600 "$install_dir/infra/migration-password"
for file in compose.onprem.yaml compose.tunnel.yaml init-postgres.sh; do
  if [[ -f "$install_dir/infra/$file" ]]; then chmod u+w "$install_dir/infra/$file"; fi
  cp "$root/infra/$file" "$install_dir/infra/$file"
done
chmod 444 "$install_dir/infra/init-postgres.sh"
for file in deploy-couple-onprem.sh receive-couple-ssh.sh; do
  cp "$root/tools/scripts/$file" "$install_dir/tools/scripts/$file"
  chmod 700 "$install_dir/tools/scripts/$file"
done
for account in backend:couple_svc migration:couple_adm; do
  file=${account%%:*}
  user=${account#*:}
  printf 'PGHOST=postgres\nPGPORT=5432\nPGDATABASE=couple\nPGUSER=%s\n' "$user" > "$install_dir/infra/$file.env"
done
# Keep the existing physical resources when the Compose project name changes.
docker --context desktop-linux volume create couple-onprem_couple-data > /dev/null
if ! docker --context desktop-linux network inspect couple-onprem > /dev/null 2>&1; then
  docker --context desktop-linux network create couple-onprem > /dev/null
fi
: > "$install_dir/infra/.env"
for service in user-api admin-api; do
  if [[ -s "$install_dir/infra/$service.image" ]]; then
    case "$service" in user-api) key=USER_API_IMAGE ;; admin-api) key=ADMIN_API_IMAGE ;; esac
    printf '%s=%s\n' "$key" "$(cat "$install_dir/infra/$service.image")" >> "$install_dir/infra/.env"
  fi
done
docker --context desktop-linux compose -f "$install_dir/infra/compose.onprem.yaml" up -d --wait --wait-timeout 120 postgres
# Also repairs an interrupted first initialization without deleting existing data.
docker --context desktop-linux compose -f "$install_dir/infra/compose.onprem.yaml" exec -T --user postgres postgres \
  bash < "$install_dir/infra/init-postgres.sh"
docker --context desktop-linux compose -f "$install_dir/infra/compose.onprem.yaml" exec -T --user postgres postgres \
  bash -c 'export PGPASSWORD="$(cat /run/secrets/service_password)"; psql -h 127.0.0.1 -U couple_svc -d couple -v ON_ERROR_STOP=1 -c "SELECT 1" > /dev/null'
printf 'Couple PostgreSQL is ready on 127.0.0.1:5433. Installed deployment files: %s\n' "$install_dir"

if [[ -s "$state_dir/tunnel.txt" ]]; then
  COUPLE_TUNNEL_TOKEN=$(cat "$state_dir/tunnel.txt") docker --context desktop-linux compose \
    -f "$install_dir/infra/compose.onprem.yaml" -f "$install_dir/infra/compose.tunnel.yaml" \
    up -d --no-deps managed-tunnel
fi
