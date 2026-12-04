#!/bin/sh
# export GITEA_TOKEN="$(cat ~/.config/ghsync/gitea.token)"
# sh ~/gh-set-sync.sh
# unset GITEA_TOKEN
set -eu

GITEA_URL="http://localhost:3000"
INTERVAL="1h"

: "${GITEA_TOKEN:?Set GITEA_TOKEN first}"

api() {
    curl -fsS \
        -H "Authorization: token $GITEA_TOKEN" \
        -H "Content-Type: application/json" \
        "$@"
}

page=1

while :; do
    repos=$(api \
        "$GITEA_URL/api/v1/user/repos?limit=50&page=$page")

    [ "$(printf '%s' "$repos" | jq 'length')" -gt 0 ] ||
        break

    printf '%s' "$repos" |
        jq -r '.[] | select(.mirror == true) | .full_name' |
        while IFS= read -r repo; do
            printf 'Updating %s ... ' "$repo"

            if api -X PATCH \
                -d "{\"mirror_interval\":\"$INTERVAL\"}" \
                "$GITEA_URL/api/v1/repos/$repo" >/dev/null
            then
                echo "OK"
            else
                echo "FAILED"
            fi
        done

    page=$((page + 1))
done
