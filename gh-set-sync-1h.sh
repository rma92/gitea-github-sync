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

# Encode a path component while keeping only RFC 3986 unreserved bytes literal.
urlencode() {
    printf '%s' "$1" | jq -sRr '@uri'
}

page=1
failed=0

while :; do
    repos=$(api \
        "$GITEA_URL/api/v1/user/repos?limit=50&page=$page")
    [ "$(printf '%s' "$repos" | jq 'length')" -gt 0 ] ||
        break

    mirrors=$(printf '%s' "$repos" |
        jq -c '.[] | select(.mirror == true) | .full_name | gsub("\\r"; "")')

    while IFS= read -r repo_json; do
        [ -n "$repo_json" ] || continue
        repo=$(printf '%s' "$repo_json" | jq -r 'gsub("\\r"; "")')
        owner=${repo%%/*}
        name=${repo#*/}
        url="$GITEA_URL/api/v1/repos/$(urlencode "$owner")/$(urlencode "$name")"
        printf 'Updating %s\n  PATCH %s ... ' "$repo" "$url"

        if api -X PATCH \
            -d "{\"mirror_interval\":\"$INTERVAL\"}" \
            "$url" >/dev/null
        then
            echo "OK"
        else
            echo "FAILED"
            failed=1
        fi
    done <<EOF
$mirrors
EOF

    page=$((page + 1))
done

exit "$failed"
