# SIT 基础服务初始化与恢复

各配置的本地源文件、远程完整路径及修改生效方式统一见 [配置文件路径索引](CONFIGURATION.md)。

更新时间：2026-11-10。本文对应独立 MySQL、Redis 的最终方案。已有环境完成初始化后无需重新执行本节；日常发布见 [运维主手册](README.md)。以下命令除“本地上传”说明外，均在目标 Linux 服务器执行，部署账号以 malonghua 为例。

## 1. 准备目录与网络

服务器需先安装 Docker Engine、Compose 插件、Nginx、OpenSSH、curl、flock 和 openssl；Docker 服务正常，部署账号有 Docker 权限。新服务器先确认 18087、18086、48080、13306 的端口占用情况。保留服务器原有毕昇和 Jenkins 服务。

```bash
sudo mkdir -p /srv/yudao-sit/{h5,admin,backend/config,backend/releases,infrastructure,db-init}
sudo mkdir -p /srv/yudao-sit/shared/{mysql-data,redis-data,backend-logs,uploads}
sudo chown malonghua:malonghua /srv/yudao-sit/{h5,admin,backend,backend/config,backend/releases,infrastructure,db-init}
sudo chown malonghua:malonghua /srv/yudao-sit/shared/{backend-logs,uploads}
chmod 700 /srv/yudao-sit/backend/config
docker network inspect yudao-sit-shared >/dev/null 2>&1 \
  || docker network create yudao-sit-shared
```

不要递归修改已有 mysql-data/redis-data 的所有者，容器需要自己的数据权限。仓库旧 init-server.sh 仍含毕昇复用逻辑及旧端口检查，当前独立部署方案使用本文步骤，不重新运行该旧脚本。

## 2. 准备密码与 Redis 配置

MySQL root、MySQL 应用账号、Redis 分别使用独立密码，建议每个密码执行一次 `openssl rand -hex 24` 生成并保存。

首次创建 MySQL root 密码文件：

```bash
cd /srv/yudao-sit/infrastructure
# 已存在 .env 时保留原文件，不重复生成或覆盖。
test ! -e .env && (umask 077; printf 'MYSQL_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 24)" > .env)
chmod 600 .env
```

密码在 .env 内安全查看、保存，初始化 SQL 时输入。已有 MySQL 数据时修改 MYSQL_ROOT_PASSWORD 环境变量不会自动修改数据库中的真实密码。

用编辑器创建 `/srv/yudao-sit/infrastructure/redis.conf`，替换 requirepass 后的占位值，不要提交含真实密码的文件：

```conf
bind 0.0.0.0
protected-mode yes
port 6379
dir /data
appendonly yes
maxmemory 128mb
maxmemory-policy noeviction
requirepass 替换为你生成并保存的Redis密码
```

让镜像内的 Redis 用户组可以读配置，避免 Permission denied：

```bash
REDIS_GID=$(docker run --rm --entrypoint id redis:7.0.4 -g redis)
sudo chown "root:$REDIS_GID" /srv/yudao-sit/infrastructure/redis.conf
sudo chmod 640 /srv/yudao-sit/infrastructure/redis.conf
```

这是仅查询镜像用户组的临时容器，不启动另一个 Redis 服务。redis.conf 挂载前必须存在且是普通文件；如果路径误成目录，先检查内容和来源，纠正后再启动，不删除数据库目录。

## 3. MySQL 与 Redis Compose

在服务器创建 `/srv/yudao-sit/infrastructure/data-compose.yaml`，以 UTF-8 保存：

```yaml
name: yudao-sit-data
services:
  mysql:
    image: mysql:8.0
    container_name: yudao-sit-mysql
    restart: unless-stopped
    mem_limit: 1g
    cpus: 1
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD:?请配置MySQL密码}
      TZ: Asia/Shanghai
    command:
      - --character-set-server=utf8mb4
      - --collation-server=utf8mb4_unicode_ci
      - --innodb-buffer-pool-size=256M
      - --max-connections=100
    ports:
      - "127.0.0.1:13306:3306"
    volumes:
      - /srv/yudao-sit/shared/mysql-data:/var/lib/mysql
    networks:
      shared:
        aliases: [sit-private-mysql]
    logging:
      driver: json-file
      options:
        max-size: "10m"
        max-file: "3"
  redis:
    image: redis:7.0.4
    container_name: yudao-sit-redis
    restart: unless-stopped
    mem_limit: 256m
    cpus: 0.5
    command: ["redis-server", "/usr/local/etc/redis/redis.conf"]
    volumes:
      - /srv/yudao-sit/shared/redis-data:/data
      - /srv/yudao-sit/infrastructure/redis.conf:/usr/local/etc/redis/redis.conf:ro
    networks:
      shared:
        aliases: [sit-private-redis]
    logging:
      driver: json-file
      options:
        max-size: "10m"
        max-file: "3"
networks:
  shared:
    external: true
    name: yudao-sit-shared
```

13306 只监听服务器 loopback，供 SSH 隧道管理；后端仍通过 Docker 网络连接 MySQL 3306。Redis 不发布宿主机端口。内存上限合计约 1.25GiB，实际用量和构建峰值需结合已有服务观察。

启动并验证配置：

```bash
cd /srv/yudao-sit/infrastructure
docker compose --env-file .env -f data-compose.yaml config --quiet
docker compose --env-file .env -f data-compose.yaml up -d
docker compose --env-file .env -f data-compose.yaml ps -a
docker logs --tail=50 yudao-sit-mysql
docker logs --tail=30 yudao-sit-redis
```

MySQL 应在首次初始化结束后出现 port 3306 的 ready for connections，Redis 应出现 Ready to accept connections。首次 MySQL 临时服务器启动、关闭属于正常流程；初始化阶段 empty password 提示不等于最终 root 密码为空。

Compose 修改后通过 up -d 应用，不是仅 restart。仅更新 Redis 用 `up -d --no-deps --force-recreate redis`；仅更新 MySQL 用 `up -d --no-deps mysql`，会短暂中断连接，数据挂载保持不变。

## 4. 一次性导入 SQL

从本地后端 `D:\Project\yudao-template-project` 上传 init-database.sh 及完整 sql/mysql 目录，保持下面结构，脚本用 LF 换行：

```text
/srv/yudao-sit/db-init/
├── deploy/sit/init-database.sh
└── sql/mysql/
    ├── ruoyi-vue-pro.sql
    ├── quartz.sql
    └── 各业务模块SQL文件
```

不是只上传 ruoyi-vue-pro.sql：脚本还会导入会员、支付、商城、公众号、BPM、CRM、ERP、MES、WMS、HRM、IM、AI 的 SQL。当前版本不再导入 IoT，已导入的 IoT 表不需要删除。不需要上传 Java 源码或 Jar。

```bash
cd /srv/yudao-sit/db-init
MYSQL_CONTAINER=yudao-sit-mysql bash deploy/sit/init-database.sh
```

| 提示 | 输入值 |
| --- | --- |
| Existing MySQL root password | infrastructure/.env 中初始化实例的 root 密码 |
| New yudao_sit application password | 另生成的至少 32 位十六进制密码，建议 openssl rand -hex 24 的输出 |
| Public admin origin | http://实际服务器IP:18086；旧提示文本中的 18081 仅是历史示例 |

输入密码时不显示字符是正常现象。脚本新建 yudao_sit、导入表、创建同名应用账号，密码之后填写 runtime.env 的 DB_PASSWORD；应用账号只授权 yudao_sit 数据库。

发现数据库已存在时脚本拒绝重复初始化。若导入中途失败，保留日志检查部分数据，不直接删库重导。日常 Jenkins 发布不执行此脚本；表结构升级使用评审后的增量 SQL。

初始化将文件存储切换为数据库存储，并使用输入的后台 origin。若当时输入了旧 18081，之后在后台“基础设施 → 文件配置”检查并更新实际域名为 http://实际IP:18086；不要为改域名重新初始化数据库。

## 5. 配置后端与 Nginx

首次从后端 runtime.env.example 上传到 `/srv/yudao-sit/backend/config/runtime.env`，按 [主手册](README.md) 填完整值和文件权限。已有环境不要用模板覆盖真实配置。REDIS_PASSWORD 与 requirepass 一致，DB_PASSWORD 使用 SQL 初始化中的应用密码，不是 root 密码。

首次部署可预拉取运行镜像：

```bash
docker pull eclipse-temurin:25-jre
```

从两个前端仓库分别上传 deploy/sit/nginx.conf 到服务器临时文件，再安装为两个独立站点，例如：

```bash
sudo cp /tmp/yudao-sit-h5.conf /etc/nginx/conf.d/yudao-sit-h5.conf
sudo cp /tmp/yudao-sit-admin.conf /etc/nginx/conf.d/yudao-sit-admin.conf
sudo nginx -t
sudo systemctl reload nginx
```

不要覆盖全局 nginx.conf 或其他站点。按现有防火墙规则允许测试人员访问 18087、18086；Jenkins 使用现有 18084。首次未发布 current 时静态页面 404 属于正常现象，发布后再验收。

## 6. 故障恢复与密码变更

- Redis 配置读取 Permission denied：重做第 2 节的组权限设置，再 `docker restart yudao-sit-redis`，确认日志和带密码 PING。
- Redis 密码变更：修改 redis.conf，重启 Redis；同步更新 runtime.env，再重新部署后端。旧连接会短暂失败，安排好操作时间。
- MySQL root 密码并非修改 .env 就生效；已有实例应通过数据库账户管理修改，再同步维护凭据文件。
- 本地 MySQL 管理连接走 SSH 隧道，方法见主手册第 6 节。若 docker port 提示未发布，补上 mysql 的 ports 后 up -d --no-deps mysql。
- 当前不需要 TDengine。旧文件 infrastructure/compose.yaml 如仅定义 TDengine，不再用于本方案。已下载但没启动的镜像不会运行占用服务内存，无需为了部署继续安装。

数据库、Redis 数据目录和应用版本分开维护，容器重建时保留 bind mount 路径。恢复备份前确认目标实例、停机要求和备份一致性，避免覆盖现有测试数据。
