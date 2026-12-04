#!/bin/sh
set -eu

GITEA_URL="http://localhost:3000"
TOKEN_FILE="$HOME/.config/ghsync/gitea.token"

GITEA_TOKEN=$(cat "$TOKEN_FILE")

api() {
    curl -fsS \
        -H "Authorization: token $GITEA_TOKEN" \
        -H "Content-Type: application/json" \
        "$@"
}

page=1
failed=0

while :; do
    repos=$(api \
        "$GITEA_URL/api/v1/user/repos?limit=50&page=$page")

    [ "$(printf '%s' "$repos" | jq 'length')" -gt 0 ] ||
        break

    mirrors=$(printf '%s' "$repos" |
        jq -r '.[] | select(.mirror == true) | .full_name')

    for repo in $mirrors; do
        printf 'Queuing %s ... ' "$repo"

        if api -X POST \
            "$GITEA_URL/api/v1/repos/$repo/mirror-sync" \
            >/dev/null
        then
            echo "OK"
        else
            echo "FAILED"
            failed=1
        fi
    done

    page=$((page + 1))
done

echo "Finished submitting mirror sync requests."
exit "$failed"
