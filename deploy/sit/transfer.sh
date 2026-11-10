#!/usr/bin/env bash
set -Eeuo pipefail
trap 'rc=$?; printf "Transfer failed at line %s (exit %s)\n" "$LINENO" "$rc" >&2; exit "$rc"' ERR
umask 077
[[ "${DEPLOY_HOST:-}" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || { echo 'Configure DEPLOY_HOST'; exit 1; }
[[ "${SSH_USER:-}" =~ ^[a-zA-Z_][a-zA-Z0-9_-]*$ ]] || { echo 'Invalid SSH username'; exit 1; }
[[ "${SSH_PORT:-22}" =~ ^[0-9]{1,5}$ ]] && ((10#${SSH_PORT:-22}>0 && 10#${SSH_PORT:-22}<65536)) || { echo 'Invalid SSH port'; exit 1; }
[[ "${RELEASE_ID:-}" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]{0,79}$ ]] || { echo 'Invalid release ID'; exit 1; }
BASE=/srv/yudao-sit/backend
WORK="$WORKSPACE/.sit-transfer"
mkdir -p "$WORK"
cp demo-server/target/demo-server.jar "$WORK/app.jar"
cp deploy/sit/compose.yaml deploy/sit/deploy.sh deploy/sit/healthcheck.sh "$WORK/"
(cd "$WORK" && sha256sum app.jar compose.yaml healthcheck.sh > release.sha256)
tar -czf "$WORK/transfer.tar.gz" -C "$WORK" compose.yaml deploy.sh healthcheck.sh app.jar release.sha256
echo 'Archive ready; connecting to deployment host'
REMOTE="umask 077; echo 'SSH connected; preparing release'; if test -e '$BASE/releases/$RELEASE_ID'; then echo 'Release already exists' >&2; exit 1; fi; mkdir -p '$BASE/releases/$RELEASE_ID'; tar -xzf - -C '$BASE/releases/$RELEASE_ID'; echo 'Upload extracted; starting deployment'; bash '$BASE/releases/$RELEASE_ID/deploy.sh' deploy '$BASE' '$RELEASE_ID'"
printf -v COMMAND 'mkdir -p %q && flock -w 600 %q bash -euc %q' "$BASE" "$BASE/.transfer.lock" "$REMOTE"
ssh -i "$SSH_KEY" -p "${SSH_PORT:-22}" -o BatchMode=yes -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=$SSH_KNOWN_HOSTS" "$SSH_USER@$DEPLOY_HOST" "$COMMAND" < "$WORK/transfer.tar.gz"
printf 'release=%s\ncommit=%s\njar_sha256=%s\n' "$RELEASE_ID" "$GIT_COMMIT" "$(sha256sum "$WORK/app.jar" | cut -d ' ' -f 1)" > "$WORK/release.txt"
rm "$WORK/app.jar" "$WORK/transfer.tar.gz"
