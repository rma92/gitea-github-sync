curl -i \
    -H "Authorization: token $(cat ~/.config/ghsync/gitea.token)" \
    http://localhost:3000/api/v1/user
