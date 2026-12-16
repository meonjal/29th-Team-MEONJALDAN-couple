#!/usr/bin/env bash
set -euo pipefail
password=$(cat /run/secrets/service_password)
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  --set=service_password="$password" <<'SQL'
SELECT format('CREATE ROLE couple_svc LOGIN PASSWORD %L', :'service_password')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'couple_svc')\gexec
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT CONNECT ON DATABASE couple TO couple_svc;
GRANT USAGE ON SCHEMA public TO couple_svc;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO couple_svc;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO couple_svc;
ALTER DEFAULT PRIVILEGES FOR ROLE couple_adm IN SCHEMA public
  GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO couple_svc;
ALTER DEFAULT PRIVILEGES FOR ROLE couple_adm IN SCHEMA public
  GRANT USAGE, SELECT ON SEQUENCES TO couple_svc;
SQL
