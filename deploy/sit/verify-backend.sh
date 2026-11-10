#!/usr/bin/env bash
set -Eeuo pipefail
[[ "${SIT_DISPOSABLE_VERIFY:-}" == 1 ]]
BASE=/srv/yudao-sit/backend
mkdir -p "$BASE/config" "$BASE/releases" /tmp/sit-docker-stub
printf 'DB_PASSWORD=fixture\n' > "$BASE/config/runtime.env"
export DOCKER_FIXTURE_STATE=/tmp/sit-docker-state
export PATH="/tmp/sit-docker-stub:$PATH"
export RUNTIME_IMAGE="sha256:$(printf '1%.0s' {1..64})"
cat > /tmp/sit-docker-stub/docker <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$1" == image && "$2" == inspect ]]; then
  if [[ "$*" == *eclipse-temurin* && "${FAIL_RUNTIME:-0}" == 1 ]]; then exit 1; fi
  if [[ "$3" == -f ]]; then echo "$RUNTIME_IMAGE"; fi
  exit
fi
if [[ "$1" == pull ]]; then [[ "${FAIL_RUNTIME:-0}" != 1 ]]; exit; fi
if [[ "$1" == inspect ]]; then
  case "$3" in
    *Health.Status*) [[ "$(cat "$DOCKER_FIXTURE_STATE")" == "${FAIL_HEALTH:-none}" ]] && echo unhealthy || echo healthy ;;
    *State.Status*) echo exited ;;
    *Image*) cat "$DOCKER_FIXTURE_STATE.image" ;;
    *Mounts*) printf '%s/app.jar\n' "$(cat "$DOCKER_FIXTURE_STATE")" ;;
    *) exit 1 ;;
  esac
  exit
fi
[[ "$1" == compose ]]
shift
while [[ "$1" == --* ]]; do shift 2; done
case "$1" in
  config) exit 0 ;;
  up)
    [[ "$*" == *--force-recreate* && "$*" == *'--pull never'* ]]
    [[ "$BACKEND_RELEASE" != "${FAIL_RELEASE:-none}" ]] || exit 1
    echo "$BACKEND_RELEASE" > "$DOCKER_FIXTURE_STATE"
    echo "$BACKEND_IMAGE" > "$DOCKER_FIXTURE_STATE.image"
    ;;
  ps) echo fixture-container ;;
  logs) echo 'fixture logs' ;;
  stop) echo stopped > "$DOCKER_FIXTURE_STATE" ;;
  *) exit 1 ;;
esac
SH
chmod +x /tmp/sit-docker-stub/docker
SCRIPT=/projects/backend/deploy/sit/deploy.sh
for version in one two three; do
  release="$BASE/releases/build-$version"
  mkdir -p "$release"
  cp /projects/backend/deploy/sit/{compose.yaml,healthcheck.sh} "$release/"
  printf 'fixture-%s\n' "$version" > "$release/app.jar"
  (cd "$release"; sha256sum app.jar compose.yaml healthcheck.sh > release.sha256)
done
one="$BASE/releases/build-one"; two="$BASE/releases/build-two"
if FAIL_HEALTH="$one" bash "$SCRIPT" deploy "$BASE" build-one; then exit 1; fi
[[ ! -e "$BASE/current" && "$(cat "$DOCKER_FIXTURE_STATE")" == stopped ]]
bash "$SCRIPT" deploy "$BASE" build-one
assert_one() { [[ "$(readlink "$BASE/current")" == releases/build-one && "$(cat "$DOCKER_FIXTURE_STATE")" == "$one" ]]; }
assert_one
if FAIL_RUNTIME=1 bash "$SCRIPT" deploy "$BASE" build-two; then exit 1; fi
assert_one
if FAIL_RELEASE="$two" bash "$SCRIPT" deploy "$BASE" build-two; then exit 1; fi
assert_one
if FAIL_HEALTH="$two" bash "$SCRIPT" deploy "$BASE" build-two; then exit 1; fi
assert_one
bash "$SCRIPT" deploy "$BASE" build-two
[[ "$(readlink "$BASE/current")" == releases/build-two && "$(cat "$DOCKER_FIXTURE_STATE")" == "$two" ]]
bash "$SCRIPT" rollback "$BASE" build-one
assert_one
printf corrupt >> "$BASE/releases/build-three/app.jar"
if bash "$SCRIPT" deploy "$BASE" build-three; then exit 1; fi
if bash "$SCRIPT" rollback "$BASE" build-three; then exit 1; fi
assert_one
legacy="$BASE/releases/build-legacy"
mkdir -p "$legacy"
printf 'services: {}\n' > "$legacy/compose.yaml"
printf 'sha256:%s\n' "$(printf '2%.0s' {1..64})" > "$legacy/image-id"
bash "$SCRIPT" rollback "$BASE" build-legacy
[[ "$(readlink "$BASE/current")" == releases/build-legacy ]]
if FAIL_HEALTH="$two" bash "$SCRIPT" deploy "$BASE" build-two; then exit 1; fi
[[ "$(readlink "$BASE/current")" == releases/build-legacy && "$(cat "$DOCKER_FIXTURE_STATE")" == "$legacy" ]]
bash "$SCRIPT" deploy "$BASE" build-one
assert_one
# Exercise the real archive and remote command with a local SSH substitute.
cat > /tmp/sit-docker-stub/ssh <<'SH'
#!/usr/bin/env bash
set -Eeuo pipefail
exec bash -c "${!#}"
SH
chmod +x /tmp/sit-docker-stub/ssh
export WORKSPACE=/tmp/backend-transfer RELEASE_ID=build-transfer
export SSH_KEY=/tmp/key SSH_KNOWN_HOSTS=/tmp/hosts SSH_USER=fixture SSH_PORT=22 DEPLOY_HOST=fixture-host GIT_COMMIT=fixture
mkdir -p "$WORKSPACE/deploy/sit" "$WORKSPACE/demo-server/target"
cp /projects/backend/deploy/sit/{transfer.sh,deploy.sh,compose.yaml,healthcheck.sh} "$WORKSPACE/deploy/sit/"
printf jar-transfer > "$WORKSPACE/demo-server/target/demo-server.jar"
(cd "$WORKSPACE"; bash deploy/sit/transfer.sh)
[[ "$(readlink "$BASE/current")" == releases/build-transfer ]]
cmp "$WORKSPACE/demo-server/target/demo-server.jar" "$BASE/current/app.jar"
[[ -s "$WORKSPACE/.sit-transfer/release.txt" && ! -e "$WORKSPACE/.sit-transfer/app.jar" && ! -e "$WORKSPACE/.sit-transfer/transfer.tar.gz" ]]
if (cd "$WORKSPACE"; bash deploy/sit/transfer.sh); then exit 1; fi
if (cd "$WORKSPACE"; DEPLOY_HOST='invalid;host' bash deploy/sit/transfer.sh); then exit 1; fi
echo 'PASS: JAR transfer, runtime failure, first failure, startup/health failure recovery, checksum rejection, forced recreation, rollback and legacy migration'
