#!/usr/bin/env bash
set -Eeuo pipefail
trap 'rc=$?; printf "Deployment failed at line %s (exit %s)\n" "$LINENO" "$rc" >&2; exit "$rc"' ERR
umask 077
ACTION=${1:?Usage: deploy.sh deploy|rollback BASE ID}
BASE=${2:?}; ID=${3:?}
[[ "$BASE" == /srv/yudao-sit/backend ]]
[[ "$ID" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$ ]]
[[ "$ACTION" == deploy || "$ACTION" == rollback ]]
[[ ! -e "$BASE/current" || -L "$BASE/current" ]] || { echo 'current must be a symlink'; exit 1; }
[[ -d "$BASE/releases" && ! -L "$BASE/releases" ]] || { echo 'releases must be an existing directory, not a symlink'; exit 1; }
exec 8>"$BASE/.deploy.lock"
flock -w 600 8
CONFIG="$BASE/config/runtime.env"
echo 'Checking server runtime configuration'
[[ -s "$CONFIG" ]] || { echo 'Initialize config/runtime.env first'; exit 1; }
[[ -r "$CONFIG" ]] || { echo 'Deployment user cannot read config/runtime.env'; exit 1; }
! grep -q REPLACE_ME "$CONFIG" || { echo 'Complete runtime.env first'; exit 1; }
RELEASE="$BASE/releases/$ID"
[[ -f "$RELEASE/compose.yaml" ]] || { echo 'Release compose.yaml is missing'; exit 1; }
# BACKEND_IMAGE also supports rollback to releases from the former image pipeline.
compose() { BACKEND_RELEASE="$1" BACKEND_IMAGE="$2" docker compose --project-name yudao-sit-backend --file "$1/compose.yaml" "$3" "${@:4}"; }
release_image() {
  local image
  if [[ -f "$1/image-id" ]]; then
    image=$(cat "$1/image-id")
  else
    (cd "$1" && sha256sum -c release.sha256 >&2) || return 1
    image=$(docker image inspect -f '{{.Id}}' eclipse-temurin:25-jre) || return 1
  fi
  [[ "$image" =~ ^sha256:[a-f0-9]{64}$ ]] || return 1
  docker image inspect "$image" >/dev/null || return 1
  printf '%s\n' "$image"
}
OLD=$(readlink "$BASE/current" || true)
[[ -z "$OLD" || "$OLD" =~ ^releases/[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$ ]] || { echo 'current must point to releases/<version> using a relative path'; exit 1; }
if [[ "$ACTION" == deploy && -f "$RELEASE/image-id" ]]; then
  (cd "$RELEASE" && sha256sum -c image.tar.gz.sha256)
  docker load -i "$RELEASE/image.tar.gz"
fi
if [[ ! -f "$RELEASE/image-id" ]]; then
  # Validate before downloading the runtime or replacing the running container.
  (cd "$RELEASE" && sha256sum -c release.sha256)
  docker image inspect eclipse-temurin:25-jre >/dev/null 2>&1 || docker pull eclipse-temurin:25-jre
fi
IMAGE=$(release_image "$RELEASE")
compose "$RELEASE" "$IMAGE" config -q
healthy() {
  local cid state actual source attempt
  for ((attempt=0; attempt<120; attempt++)); do
    cid=$(compose "$1" "$2" ps -q backend)
    if [[ -n "$cid" ]]; then
      state=$(docker inspect -f '{{.State.Health.Status}}' "$cid")
      actual=$(docker inspect -f '{{.Image}}' "$cid")
      if [[ "$state" == healthy && "$actual" == "$2" ]]; then
        if [[ -f "$1/image-id" ]]; then return 0; fi
        source=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/app/app.jar"}}{{.Source}}{{end}}{{end}}' "$cid")
        if [[ "$source" == "$1/app.jar" ]]; then return 0; fi
      fi
      [[ "$(docker inspect -f '{{.State.Status}}' "$cid")" != exited ]] || return 1
    fi
    sleep 2
  done
  return 1
}
# Keep at most three releases, including current and the previous running version.
# Called under the publication lock, only after successful verification.
prune_releases() {
  local root name path kept=0
  local -a versions=() candidates=()
  root=$(realpath -e -- "$BASE/releases")
  [[ ! -L "$BASE/releases" ]] || return 1
  mapfile -t versions < <(find "$root" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' | LC_ALL=C sort -k1,1nr -k2,2 | cut -d ' ' -f 2-)
  # Validate every deletion candidate before removing anything.
  for name in "${versions[@]}"; do
    [[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$ ]] || return 1
    path="$root/$name"
    [[ ! -L "$path" && "$(realpath -e -- "$path")" == "$root/$name" ]] || return 1
    if [[ "$name" == "$ID" || "releases/$name" == "$OLD" ]]; then
      kept=$((kept + 1))
    else
      candidates+=("$name")
    fi
  done
  for name in "${candidates[@]}"; do
    if ((kept < 3)); then
      kept=$((kept + 1))
    else
      echo "Removing expired release: $name"
      rm -rf -- "$root/$name"
    fi
  done
}

if compose "$RELEASE" "$IMAGE" up -d --force-recreate --no-build --pull never backend && healthy "$RELEASE" "$IMAGE"; then
  ln -s "releases/$ID" "$BASE/.current-$ID-$$"
  mv -Tf "$BASE/.current-$ID-$$" "$BASE/current"
  if [[ -n "$OLD" ]]; then printf '%s\n' "$OLD" > "$BASE/previous"; fi
  printf '%s %s %s\n' "$(date -u +%FT%TZ)" "$ACTION" "$ID" >> "$BASE/history.log"
  prune_releases
  if [[ -f "$RELEASE/image.tar.gz" ]]; then rm "$RELEASE/image.tar.gz"; fi
else
  compose "$RELEASE" "$IMAGE" logs --tail 150 backend >&2 || true
  if [[ -n "$OLD" ]]; then
    if OLD_IMAGE=$(release_image "$BASE/$OLD") && compose "$BASE/$OLD" "$OLD_IMAGE" up -d --force-recreate --no-build --pull never backend && healthy "$BASE/$OLD" "$OLD_IMAGE"; then
      echo 'Restored previous healthy backend' >&2
    else
      echo 'Backend rollback also failed; inspect container logs' >&2
    fi
  else
    compose "$RELEASE" "$IMAGE" stop backend || true
    echo 'First deployment failed; stopped the unhealthy backend' >&2
  fi
  exit 1
fi
