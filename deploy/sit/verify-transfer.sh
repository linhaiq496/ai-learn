#!/usr/bin/env bash
set -Eeuo pipefail
[[ "${SIT_DISPOSABLE_VERIFY:-}" == 1 ]]
mkdir -p /tmp/sit-ssh-stub
cat > /tmp/sit-ssh-stub/ssh <<'SH'
#!/usr/bin/env bash
set -Eeuo pipefail
# Execute only the final, already quoted remote command in this disposable container.
exec bash -c "${!#}"
SH
chmod +x /tmp/sit-ssh-stub/ssh
export PATH="/tmp/sit-ssh-stub:$PATH"
export SSH_KEY=/tmp/unused-key SSH_KNOWN_HOSTS=/tmp/unused-hosts SSH_USER=fixture SSH_PORT=22 DEPLOY_HOST=fixture-host
export GIT_COMMIT=fixture-commit
for project in h5 admin; do
  export WORKSPACE="/tmp/sit-transfer-$project" RELEASE_ID="build-transfer-$project"
  export DEPLOY_DIR="/srv/yudao-sit/$project" DIST_DIR="$WORKSPACE/dist"
  export SITE_URL=http://127.0.0.1:18080
  if [[ "$project" == admin ]]; then SITE_URL=http://127.0.0.1:18081; fi
  mkdir -p "$WORKSPACE/deploy/sit" "$DIST_DIR"
  cp "/projects/$project/deploy/sit/"{publish,check-http,transfer}.sh "$WORKSPACE/deploy/sit/"
  printf '<html><script src="/releases/%s/entry.js"></script></html>\n' "$RELEASE_ID" > "$DIST_DIR/index.html"
  printf 'console.log("transfer");\n' > "$DIST_DIR/entry.js"
  bash "$WORKSPACE/deploy/sit/transfer.sh"
  [[ "$(readlink "$DEPLOY_DIR/current")" == "releases/$RELEASE_ID" ]]
  [[ -s "$WORKSPACE/.sit-transfer/release.txt" && ! -e "$WORKSPACE/.sit-transfer/site.tar.gz" ]]
  if DEPLOY_HOST='invalid;host' bash "$WORKSPACE/deploy/sit/transfer.sh"; then exit 1; fi
  echo "PASS: $project actual transfer archive, remote quoting, lock, checksum and publication (SSH substituted)"
done
