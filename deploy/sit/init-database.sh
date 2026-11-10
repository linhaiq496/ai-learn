#!/usr/bin/env bash
set -Eeuo pipefail
# Import ONLY into a new, empty yudao_sit database. Never run on each deployment.
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
CONTAINER=${MYSQL_CONTAINER:-bisheng-mysql}
read -rsp 'Existing MySQL root password: ' MYSQL_ADMIN_PASSWORD; echo
read -rsp 'New yudao_sit application password (32+ hex characters): ' APP_PASSWORD; echo
[[ "$APP_PASSWORD" =~ ^[a-fA-F0-9]{32,}$ ]] || { echo 'Use openssl rand -hex 24 to generate the password'; exit 1; }
read -rp 'Public admin origin (http://IP:18081): ' ADMIN_ORIGIN
[[ "$ADMIN_ORIGIN" =~ ^https?://[a-zA-Z0-9][a-zA-Z0-9.:-]*$ ]] || exit 1
mysql_root() { docker exec -i -e MYSQL_PWD="$MYSQL_ADMIN_PASSWORD" "$CONTAINER" mysql -uroot --default-character-set=utf8mb4 --batch --skip-column-names "$@"; }
existing=$(printf "SELECT COUNT(*) FROM information_schema.SCHEMATA WHERE SCHEMA_NAME='yudao_sit';" | mysql_root)
[[ "$existing" == 0 ]] || { echo 'yudao_sit already exists; refusing destructive/repeated initialization'; exit 1; }
# Resolve all inputs BEFORE creating the database.
files=("$ROOT/sql/mysql/ruoyi-vue-pro.sql")
for module in member pay mall mp bpm crm erp iot mes wms hrm im ai; do
  matches=("$ROOT/sql/mysql/$module-"*.sql)
  [[ ${#matches[@]} == 1 && -f "${matches[0]}" ]] || { echo "Ambiguous/missing SQL for $module"; exit 1; }
  files+=("${matches[0]}")
done
files+=("$ROOT/sql/mysql/quartz.sql")
for file in "${files[@]}"; do
  ! grep -Ei '^\s*(USE\s|CREATE\s+DATABASE|DROP\s+DATABASE)' "$file" >/dev/null || { echo "Unexpected database statement: $file"; exit 1; }
done
printf 'CREATE DATABASE `yudao_sit` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;\n' | mysql_root
for file in "${files[@]}"; do echo "Importing $(basename "$file")"; mysql_root yudao_sit < "$file"; done
# DB storage avoids activating the bundled external object-storage examples in SIT.
mysql_root yudao_sit <<SQL
UPDATE infra_file_config SET master=b'0';
UPDATE infra_file_config SET master=b'1', config=JSON_SET(config, '$.domain', '$ADMIN_ORIGIN') WHERE id=4;
CREATE USER 'yudao_sit'@'%' IDENTIFIED BY '$APP_PASSWORD';
GRANT ALL PRIVILEGES ON yudao_sit.* TO 'yudao_sit'@'%';
SQL
unset MYSQL_ADMIN_PASSWORD APP_PASSWORD
echo 'Initialization complete. Configure DB_PASSWORD in backend/config/runtime.env.'
echo 'If an import fails, preserve the output and inspect the partial database; this script will refuse a second import.'
