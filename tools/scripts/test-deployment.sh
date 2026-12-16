#!/usr/bin/env bash
set -euo pipefail
receiver=tools/scripts/receive-couple-ssh.sh
[[ $(SSH_ORIGINAL_COMMAND=couple-check-v1 bash "$receiver") == couple-receiver-v1 ]]
if SSH_ORIGINAL_COMMAND=unexpected bash "$receiver"; then exit 1; fi
if printf 'ghcr.io/other/image:latest\nactor\ntoken\n' |
  SSH_ORIGINAL_COMMAND=couple-deploy-v1 bash "$receiver"; then exit 1; fi

scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
export GITHUB_REPOSITORY=meonjal/29th-Team-MEONJALDAN-couple
export CI_RUN_ID=123 GITHUB_OUTPUT="$scratch/output"
export PREFIX="ghcr.io/${GITHUB_REPOSITORY,,}"
export DIGEST
DIGEST=$(printf '%064d' 1)
gh() {
  case "$1 $2" in
    'api '*/workflows/backend-ci.yml) echo 42 ;;
    'api '*/runs/123)
      jq -n --arg repo "$GITHUB_REPOSITORY" --arg branch "$BRANCH" \
        '{workflow_id:42,head_repository:{full_name:$repo},head_branch:$branch,event:"workflow_dispatch",conclusion:"success",run_attempt:1,head_sha:"abc"}' ;;
    'run download')
      local service=${!#}
      service=${service##*/}
      [[ "$*" == *"--name deployment-image-$service-1 "* ]] || exit 1
      [[ "$service" != "${MISSING:-}" ]] || exit 1
      mkdir -p "${!#}"
      jq -n --arg service "$service" --arg image "$PREFIX-${OVERRIDE:-$service}@sha256:$DIGEST" \
        '{sha:"abc",images:{($service):$image}}' > "${!#}/images.json" ;;
    *) exit 1 ;;
  esac
}
export -f gh
resolve=tools/scripts/resolve-deployment-images.sh
for target in user-api admin-api all; do
  : > "$GITHUB_OUTPUT"
  BRANCH=main TARGET="$target" bash "$resolve"
  jq -e --arg target "$target" --arg prefix "$PREFIX" --arg digest "$DIGEST" '
    (map(.service) | sort) == (if $target == "all" then ["admin-api","user-api"] else [$target] end)
    and all(.[]; .image == ($prefix + "-" + .service + "@sha256:" + $digest))
  ' <<<"$(cut -d= -f2- "$GITHUB_OUTPUT")"
done
if BRANCH=feature TARGET=user-api bash "$resolve"; then exit 1; fi
if BRANCH=main TARGET=user-api OVERRIDE=admin-api bash "$resolve"; then exit 1; fi
if BRANCH=main TARGET=all MISSING=admin-api bash "$resolve"; then exit 1; fi
