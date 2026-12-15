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
export IMAGE
IMAGE="ghcr.io/${GITHUB_REPOSITORY,,}-backend@sha256:$(printf '%064d' 1)"
gh() {
  case "$1 $2" in
    'api '*/workflows/backend-ci.yml) echo 42 ;;
    'api '*/runs/123)
      jq -n --arg repo "$GITHUB_REPOSITORY" --arg branch "$BRANCH" \
        '{workflow_id:42,head_repository:{full_name:$repo},head_branch:$branch,event:"workflow_dispatch",conclusion:"success",run_attempt:1,head_sha:"abc"}' ;;
    'run download')
      mkdir -p "${!#}"
      jq -n --arg image "$IMAGE" '{sha:"abc",images:{backend:$image}}' > "${!#}/images.json" ;;
    *) exit 1 ;;
  esac
}
export -f gh
resolve=tools/scripts/resolve-deployment-images.sh
BRANCH=main bash "$resolve"
jq -e --arg image "$IMAGE" '.[0].image == $image' <<<"$(cut -d= -f2- "$GITHUB_OUTPUT")"
if BRANCH=feature bash "$resolve"; then exit 1; fi
if BRANCH=main IMAGE=ghcr.io/other/image:latest bash "$resolve"; then exit 1; fi
