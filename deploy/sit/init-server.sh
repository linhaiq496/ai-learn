#!/usr/bin/env bash
set -Eeuo pipefail
# Run once as root on the actual SIT host, after installing nginx and Docker Compose.
[[ "$EUID" == 0 ]] || { echo 'Run as root'; exit 1; }
DEPLOY_USER=${1:?Usage: sudo bash init-server.sh existing-deploy-user}
id "$DEPLOY_USER" >/dev/null
for tool in docker nginx curl flock ss; do command -v "$tool" >/dev/null; done
docker compose version >/dev/null
for port in 18080 18081 48080; do
  if ss -H -lnt "sport = :$port" | grep -q .; then echo "Port $port already in use; inspect before initialization"; exit 1; fi
done
for dir in h5 admin backend/config backend/releases infrastructure shared/backend-logs shared/uploads shared/tdengine-data shared/tdengine-logs; do
  install -d -m 755 -o "$DEPLOY_USER" -g "$(id -gn "$DEPLOY_USER")" "/srv/yudao-sit/$dir"
done
chmod 700 /srv/yudao-sit/backend/config
docker network inspect yudao-sit-shared >/dev/null 2>&1 || docker network create yudao-sit-shared
for pair in bisheng-mysql:yudao-sit-mysql bisheng-redis:yudao-sit-redis; do
  container=${pair%%:*}; alias=${pair#*:}
  docker inspect "$container" >/dev/null
  if [[ "$(docker inspect -f '{{with index .NetworkSettings.Networks "yudao-sit-shared"}}attached{{end}}' "$container")" != attached ]]; then
    docker network connect --alias "$alias" yudao-sit-shared "$container"
  fi
done
echo 'Directories and shared network ready. Existing containers were not restarted.'
echo 'Persist the additional network in the existing MySQL/Redis Compose definitions before recreating those containers.'
