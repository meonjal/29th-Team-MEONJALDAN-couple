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
[[ "$actor" =~ ^[a-zA-Z0-9_-]+$ && -n "$token" ]] || exit 65
export IMAGE GITHUB_ACTOR="$actor" GHCR_TOKEN="$token"
unset token
exec </dev/null
exec "$(dirname "$0")/deploy-couple-onprem.sh"
