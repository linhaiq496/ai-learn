#!/usr/bin/env bash
set -Eeuo pipefail
# Run ONLY in the disposable verification container described in verify-local.cjs.
[[ "${SIT_DISPOSABLE_VERIFY:-}" == 1 ]]
for project in h5 admin backend; do
  while IFS= read -r file; do bash -n "$file"; done < <(find "/projects/$project/deploy/sit" -name '*.sh')
done
for project in h5 admin; do
  BASE="/srv/yudao-sit/$project"
  SCRIPT="/projects/$project/deploy/sit"
  PORT=18080; DIST=/projects/h5/dist/h5
  if [[ "$project" == admin ]]; then PORT=18081; DIST=/projects/admin/apps/web-antd/dist; fi
  URL="http://127.0.0.1:$PORT"
  ID=build-local-check
  [[ -s "$DIST/index.html" ]]
  mkdir -p "$BASE" /tmp/sit-fixture
  cp -a "$DIST/." /tmp/sit-fixture/
  printf '%s\n' "$ID" > /tmp/sit-fixture/release-id.txt
  tar -czf /tmp/sit-real.tar.gz -C /tmp/sit-fixture .
  bash "$SCRIPT/publish.sh" deploy "$BASE" "$ID" /tmp/sit-real.tar.gz "$URL"
  [[ "$(readlink "$BASE/current")" == "releases/$ID" ]]
  if [[ "$project" == admin ]]; then
    grep -F '"VITE_GLOB_API_URL":"/admin-api"' "$BASE/current/"_app-config-*.js
    ! grep -F '127.0.0.1:48080' "$BASE/current/"_app-config-*.js
  else
    grep -l 'base:"/releases/build-local-check/",assets:"assets",routerBase:"/"' "$BASE/current/assets/"index-*.js >/dev/null
  fi
  mkdir -p /tmp/sit-next
  printf '<html><script type="module" src="/releases/build-next/entry.js"></script></html>\n' > /tmp/sit-next/index.html
  printf 'console.log("new");\n' > /tmp/sit-next/entry.js
  printf 'build-next\n' > /tmp/sit-next/release-id.txt
  tar -czf /tmp/sit-next.tar.gz -C /tmp/sit-next .
  bash "$SCRIPT/publish.sh" deploy "$BASE" build-next /tmp/sit-next.tar.gz "$URL"
  [[ "$(readlink "$BASE/current")" == releases/build-next ]]
  OLD_ASSET=$(grep -oE 'src="[^"]+\.js"' "$BASE/releases/$ID/index.html" | head -1 | cut -d '"' -f 2)
  curl -fsS "$URL$OLD_ASSET" -o /tmp/sit-old-asset
  cmp "$BASE$OLD_ASSET" /tmp/sit-old-asset
  # Reusing a release must fail without switching.
  if bash "$SCRIPT/publish.sh" deploy "$BASE" build-next /tmp/sit-next.tar.gz "$URL"; then exit 1; fi
  # A wrong HTTP origin must restore the existing entry after activation.
  sed 's/build-next/build-fail/g' /tmp/sit-next/index.html > /tmp/sit-next/index.new
  mv /tmp/sit-next/index.new /tmp/sit-next/index.html
  printf 'build-fail\n' > /tmp/sit-next/release-id.txt
  tar -czf /tmp/sit-fail.tar.gz -C /tmp/sit-next .
  if bash "$SCRIPT/publish.sh" deploy "$BASE" build-fail /tmp/sit-fail.tar.gz http://127.0.0.1:1; then exit 1; fi
  [[ "$(readlink "$BASE/current")" == releases/build-next ]]
  bash "$SCRIPT/publish.sh" rollback "$BASE" "$ID" '' "$URL"
  [[ "$(readlink "$BASE/current")" == "releases/$ID" ]]
  prefix=app-api; if [[ "$project" == admin ]]; then prefix=admin-api; fi
  [[ "$(curl -s -o /dev/null -w '%{http_code}' "$URL/$prefix/__probe")" == 502 ]]
  [[ "$(curl -s -o /dev/null -w '%{http_code}' "$URL/releases/$ID/.hidden")" == 403 ]]
  rm -rf /tmp/sit-fixture /tmp/sit-next
  echo "PASS: $project real build, publication, old assets, cache, routes, failure recovery and rollback"
done
