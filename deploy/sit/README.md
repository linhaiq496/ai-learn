# 三项目 SIT 自动部署与运维手册

更新时间：2026-11-10。用户已确认三个项目的自动化搭建完成。本手册按当前仓库配置及本次服务器操作整理，供日常发布、排障和交接使用。服务器 IP、GitLab 地址及 Jenkins 实际任务名以现场配置为准，不在文档中保存密码或私钥。

新服务器搭建、完整 MySQL/Redis 配置和首次 SQL 导入见 [基础服务初始化](INFRASTRUCTURE.md)。历史本地检查见 [验证记录](VERIFICATION.md)，其中旧端口、Docker 构建与 TDengine 记录不代表当前方案。

查找文件位置及修改生效方式见 [三项目配置文件路径索引](CONFIGURATION.md)，包含所有项目的本地源配置、远程站点、后端参数、数据库/Redis、Jenkins 凭据及版本文件位置。

## 1. 最终方案

三个独立 GitLab 仓库各对应一个 Jenkins Pipeline，监听 `sit` 分支，推送哪个项目就构建并发布哪个项目，无人工发布审批。

| 项目 | 本地仓库 | 构建产物 | 服务器运行方式 | 访问入口 |
| --- | --- | --- | --- | --- |
| 商城 H5 | `D:\Project\yudao-template-project-min-font` | `dist/h5` | 宿主机 Nginx 静态站点 | `http://服务器IP:18087` |
| 管理后台 | `D:\Project\my-awesome-font-project`，应用 `apps/web-antd` | `apps/web-antd/dist` | 宿主机 Nginx 静态站点 | `http://服务器IP:18086` |
| Java 后端 | `D:\Project\yudao-template-project` | `demo-server/target/demo-server.jar` | Docker Compose 挂载 Jar | 宿主机 `127.0.0.1:48080` |

前端不运行 Node.js 服务。三个项目直接在 Jenkins Linux 节点上构建，后端上传 Jar 后重建 Java 运行容器，不构建或上传业务 Docker 镜像。三个仓库无需合并，也无需在部署目录保存完整源码。

商城独立使用 MySQL、Redis 容器，不复用毕昇实例。IoT 已从后端构建与加载依赖中停用，不需要 TDengine；已导入的 IoT 表可保留。其他已启用业务模块没有在本次调整中全部裁剪。

```text
GitLab sit 推送 → 对应 Jenkins 任务 → 构建 → SSH 上传 → 发布检查
浏览器 → Nginx :18087 / :18086 → 后端 :48080
后端 → yudao-sit-shared Docker 网络 → MySQL、Redis
```

当前 H5/后台端口分别是 18087/18086，早期方案的 18080/18081 已过时，后端 origin、Jenkins PUBLIC_H5_ORIGIN、文件存储域名应同步使用当前端口。

## 2. 服务器目录与服务

```text
/srv/yudao-sit/
├── h5/                          # current -> releases/版本号；incoming、releases
├── admin/                       # 同 h5
├── backend/
│   ├── config/runtime.env       # 服务器维护的运行参数
│   ├── releases/版本号/         # app.jar、compose.yaml、检查和部署脚本
│   ├── current -> releases/版本号
│   ├── previous                # 旧版本路径记录
│   └── history.log
├── infrastructure/
│   ├── data-compose.yaml       # 独立 MySQL、Redis
│   ├── .env                    # MySQL root 密码
│   └── redis.conf              # Redis 配置及密码
├── db-init/                    # 一次性 SQL 导入文件
└── shared/
    ├── mysql-data/
    ├── redis-data/
    ├── backend-logs/
    └── uploads/
```

Jenkins 工作区独立于上述目录，保存检出的代码、构建缓存和临时产物。

| 服务 | 容器名/进程 | Docker 网络别名 | 宿主机端口 |
| --- | --- | --- | --- |
| H5 | Nginx | — | 18087 |
| 后台 | Nginx | — | 18086 |
| 后端 | yudao-sit-backend-backend-1 | — | 127.0.0.1:48080 |
| MySQL 8.0 | yudao-sit-mysql | sit-private-mysql | 启用本地管理映射后为 127.0.0.1:13306 |
| Redis 7.0.4 | yudao-sit-redis | sit-private-redis | 不发布宿主机端口 |
| 现有 Jenkins | jenkins_server | — | Web 18084，Agent 18085 |

后端与数据库均加入外部网络 `yudao-sit-shared`。同一行的容器名和别名指向同一容器，后端统一使用 sit-private-*，本地电脑不能直接解析这些名称。

Nginx 配置来自各前端仓库的 deploy/sit/nginx.conf：H5 代理 `/app-api/`，后台代理 `/admin-api/`，两者代理 `/infra/ws`，均指向 127.0.0.1:48080。后台使用 history 路由，Nginx 的 SPA 回退支持子页面直达和刷新。HTML 不缓存，版本资源保存在 `/releases/版本号/`。

### 远程 Nginx 配置文件位置

| 站点 | 本地配置源文件 | 远程服务器生效文件 | 页面目录 |
| --- | --- | --- | --- |
| H5，18087 | `D:\Project\yudao-template-project-min-font\deploy\sit\nginx.conf` | `/etc/nginx/conf.d/yudao-sit-h5.conf` | `/srv/yudao-sit/h5/current` |
| 后台，18086 | `D:\Project\my-awesome-font-project\deploy\sit\nginx.conf` | `/etc/nginx/conf.d/yudao-sit-admin.conf` | `/srv/yudao-sit/admin/current` |

在远程服务器查看或修改 H5 配置：

```bash
sudo cat /etc/nginx/conf.d/yudao-sit-h5.conf
sudo nano /etc/nginx/conf.d/yudao-sit-h5.conf
sudo nginx -t && sudo systemctl reload nginx
```

后台操作时替换为 yudao-sit-admin.conf。当前 Jenkins 日常发布更新页面产物，不自动覆盖 /etc/nginx/conf.d/ 中的配置；修改仓库 nginx.conf 后须手动同步到对应远程文件，再检查并重新加载。不要覆盖全局 nginx.conf 或其他已有站点。

## 3. Jenkins、GitLab 配置

三个普通 Pipeline 可命名为 yudao-sit-h5、yudao-sit-admin、yudao-sit-backend，实际任务名以 Jenkins 为准：

- Definition：Pipeline script from SCM；SCM：Git，各自使用自己的仓库与检出凭据。
- Branch Specifier：`*/sit`；Script Path：`Jenkinsfile`。
- GitLab Push 触发仅包含 sit；Webhook URL、Secret Token 使用任务界面提供的值，通常 URL 为 `http://服务器IP:18084/project/实际任务名`。
- 三个任务共用节点标签 sit-builder 和资源锁 yudao-sit-heavy-work；建议执行器为 1，避免重型构建同时占用内存。

| 配置 | 当前要求 |
| --- | --- |
| NodeJS 工具 node24 | Node.js 24.16.0，两个前端使用 |
| H5 pnpm | 12.16.1，由仓库 packageManager/Corepack 固定 |
| 后台 pnpm | 11.16.0，由仓库 packageManager/Corepack 固定 |
| JDK 工具 jdk25 | JDK 25，后端构建使用 |
| Maven 工具 mvn | 建议 3.9.11 |
| 凭据 192.168.0.188-ssh-login | SSH Username with private key，部署账号 malonghua |
| 凭据 192.168.0.188-hosts | Secret file，核验过的 known_hosts |
| DEPLOY_HOST | 实际服务器 IP/主机名，不带协议、端口 |
| SSH_PORT | 实际 SSH 端口，默认 22 |
| PUBLIC_H5_ORIGIN | 两个前端均填 `http://实际IP:18087`，用于 H5 和后台商城预览 |
| RUN_TESTS | 后端默认 false，开启后运行完整 verify |

所需插件：Pipeline、Git、GitLab、Credentials Binding、Lockable Resources、Timestamper、NodeJS；使用 SSH 执行节点时还需 SSH Build Agents。当前三个流水线不依赖 Docker Pipeline。节点需 Git、Bash、SSH、tar、gzip、sha256sum、flock 和依赖下载网络，部署账号在目标主机需要 Docker 权限。

前端通过 Corepack 和 `.ci-home/bin` 提供 pnpm，使用 frozen lockfile 安装，不要强行统一两个仓库的 pnpm 版本。后台必须执行 `pnpm --filter @vben/web-antd run build:sit`，使 Vben 插件正确读取 SIT 模式；当前构建不额外执行类型检查或 lint。

后端默认 `mvn -B -ntp -pl demo-server -am clean package -DskipTests`，仍编译测试源码；RUN_TESTS=true 时执行 clean verify。历史检查有 42 个 infra 代码生成快照失败，见验证记录；跳过执行测试不代表全部测试通过。

前端 Node 堆上限 2304MiB，后端 Maven JVM 堆上限 2048MiB、可见处理器数 2。当前直接在节点构建，这些参数不是每次构建 3GiB/2 核的系统硬限制；需要硬限制时配置 Agent 的 systemd/cgroup 或容器。运行后端容器仍限制 2304MiB、2 CPU、Java 堆最大 1280MiB。

## 4. 后端运行参数

服务器文件 `/srv/yudao-sit/backend/config/runtime.env`，以 [runtime.env.example](runtime.env.example) 为模板：

```dotenv
DB_URL=jdbc:mysql://sit-private-mysql:3306/yudao_sit?useSSL=false&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true&rewriteBatchedStatements=true&nullCatalogMeansCurrent=true
DB_USERNAME=yudao_sit
DB_PASSWORD=填写SQL初始化时的应用账号密码
REDIS_HOST=sit-private-redis
REDIS_PORT=6379
REDIS_DATABASE=0
REDIS_PASSWORD=填写redis.conf中设置的密码
ADMIN_ORIGIN=http://实际服务器IP:18086
H5_ORIGIN=http://实际服务器IP:18087
TENCENT_LBS_KEY=
```

替换中文占位值和 IP。DB_PASSWORD 不是 MySQL root 密码；Redis 使用独立实例的 0 号库。密码不提交 Git。此文件按 Docker env_file 读取，不要当 Shell 脚本 source。

```bash
sudo chown malonghua:malonghua /srv/yudao-sit/backend/config/runtime.env
chmod 600 /srv/yudao-sit/backend/config/runtime.env
```

腾讯地图密钥可留空，定位等地图功能需要有效密钥。真实微信登录需另配 WX_MP_APP_ID、WX_MP_SECRET、WX_MINIAPP_APP_ID、WX_MINIAPP_SECRET；支付和回调另需真实渠道及域名配置。

删除旧文件中的三个 TDENGINE_* 项，尤其不要留下 REPLACE_ME；如有 config/application-sit.yaml，也检查是否残留 TDengine 数据源。配置不随发布覆盖；修改 env_file 后重新部署或重建后端容器，单纯 docker restart 不会读取修改后的 env_file。

SIT 默认关闭 Quartz、API 加密、Swagger 和 Spring Boot Admin 注册，使用 sit profile；保留 Flowable 首次建表行为。Actuator 通过宿主机本地访问。

## 5. 日常发布、检查与回退

1. 修改对应仓库，完成必要检查，提交并推送到 sit。
2. 查看对应 Jenkins 任务，等待共用锁是正常排队，也可以手动触发。
3. 多项目有接口依赖时先部署兼容的后端，再部署前端。
4. 成功后检查首页、后台登录、验证码、商品、订单、上传、WebSocket 和子页面刷新。

流水线生成唯一 build-... 版本，成功后归档 .sit-transfer/release.txt，记录版本与提交。Jenkins 保留最近 15 次记录和 5 份归档元数据。

服务器检查命令：

```bash
readlink /srv/yudao-sit/h5/current
readlink /srv/yudao-sit/admin/current
readlink /srv/yudao-sit/backend/current
curl -I http://127.0.0.1:18087/
curl -I http://127.0.0.1:18086/
curl --fail http://127.0.0.1:48080/actuator/health
docker ps -a --filter name=yudao-sit
docker logs --tail=200 yudao-sit-backend-backend-1
```

后端健康接口应返回 HTTP 200、包含 status UP。发布成功不替代业务验收。

前端原子切换 current，HTTP 检查失败自动恢复；后端健康失败尝试恢复上一版，首次失败停止异常后端，单实例替换有短暂中断。手动回退时将“脚本所在版本”和“目标旧版本”替换为真实目录名：

```bash
bash /srv/yudao-sit/h5/incoming/脚本所在版本/deploy/sit/publish.sh \
  rollback /srv/yudao-sit/h5 目标旧版本 '' http://127.0.0.1:18087
bash /srv/yudao-sit/admin/incoming/脚本所在版本/deploy/sit/publish.sh \
  rollback /srv/yudao-sit/admin 目标旧版本 '' http://127.0.0.1:18086
bash /srv/yudao-sit/backend/current/deploy.sh \
  rollback /srv/yudao-sit/backend 目标旧版本
```

回退不恢复数据库结构、Redis 数据或服务器配置。每次发布或回退验证成功后，自动清理 releases，包含当前版本在内最多保留 3 个版本：优先保留当前版本及上一次运行的版本，其余按版本目录修改时间由新到旧补足。验证失败不执行清理；已有超量版本在下一次成功发布或回退时清理。被清理版本无法再回退，仍停留在该版本的前端页面可能需要刷新。incoming 中的脚本记录和 history.log 不属于版本产物，不在此清理范围。三个项目分别独立保留最多 3 个版本；后端仅清理 releases 内的版本目录，不删除数据库、Redis、上传目录和 config 配置。升级数据库前备份；MySQL 用一致性逻辑备份或停机备份，不能把运行中 mysql-data 的普通复制当作完整备份。定期备份上传目录和配置，密码文件单独保管，不执行全局 Docker prune 或删除 shared 数据。

本地运行 `bash deploy/sit/verify-retention.sh` 可验证三个项目的版本数量上限、回退版本保护及清理路径校验；仅使用临时目录，不连接服务器。

## 6. 数据库检查与本地连接

服务器检查容器及内部响应：

```bash
docker compose -f /srv/yudao-sit/infrastructure/data-compose.yaml ps -a
docker exec -it yudao-sit-mysql mysql -uyudao_sit -p yudao_sit
# 进入 MySQL 后执行 SHOW TABLES LIKE 'product_%';，完成后 exit;
docker exec -it yudao-sit-redis redis-cli --askpass PING
```

Redis 输入密码后应返回 PONG。容器 Up 仅表示进程运行。与后端同网络测试别名：

```bash
docker run --rm -it --network yudao-sit-shared mysql:8.0 \
  mysql -h sit-private-mysql -P 3306 -uyudao_sit -p yudao_sit
docker run --rm -it --network yudao-sit-shared redis:7.0.4 \
  redis-cli -h sit-private-redis -p 6379 --askpass PING
```

本地电脑使用 SSH 隧道。前提是 MySQL 配置了 127.0.0.1:13306:3306 映射：

```bash
docker port yudao-sit-mysql 3306
# 应输出 127.0.0.1:13306；没有映射时按基础服务文档添加。
```

方式一：数据库工具启用 SSH 隧道，SSH 主机填实际服务器 IP、端口填实际 SSH 端口、用户 malonghua；数据库目标填 127.0.0.1:13306，数据库和用户均为 yudao_sit，密码为应用账号密码。

方式二：本地 PowerShell 建立隧道，保持窗口打开：

```powershell
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:23306:127.0.0.1:13306 malonghua@服务器IP
```

非默认 SSH 端口增加 -p 实际端口。数据库工具关闭内置 SSH 隧道，连接 127.0.0.1:23306。两种方式任选其一，不需对外开放 13306，也不能在本地直接使用 sit-private-mysql。

## 7. 常见故障

| 现象 | 检查与处理 |
| --- | --- |
| YAML invalid trailing UTF-8 octet | 保存为 UTF-8；确认原文件为 GBK/GB18030 后备份、iconv 转换，Compose config --quiet 验证后替换，不能盲目重复转换。 |
| Initialize config/runtime.env first | 文件须存在、非空、部署账号可读。 |
| Complete runtime.env first | 填完 REPLACE_ME，删除旧 TDENGINE_* 占位配置。 |
| SQL 初始化要求重新生成密码 | 新应用密码至少 32 位十六进制；运行 openssl rand -hex 24，粘贴输出值而不是命令。 |
| yudao_sit 已存在，拒绝初始化 | 检查实际导入结果；不能删库重导，后续使用增量 SQL。 |
| Redis Restarting / Permission denied | redis.conf 必须为文件且容器 Redis 用户可读；按基础服务文档设组与 640 权限后重启。 |
| no public port 3306 published | 添加 loopback 端口映射并重建 mysql；Docker 网络内连接 3306 不依赖此映射。 |
| 本地 MySQL Communications link failure / timeout | 依次查 SSH、服务器 13306 映射和数据库目标地址。 |
| tradeConfigController 注入失败 | 本次发现 SIT 漏掉 demo.tencent-lbs-key，已加入可选 TENCENT_LBS_KEY；发布修复后的版本，其他同类问题仍需看异常链。 |
| 健康检查 Connection refused | 应用尚未监听 48080，查看启动异常；短暂拒绝连接不能单独认定为根因。 |
| 退出码 143、OOMKilled=false | 与部署脚本停止容器一致，不是最初失败原因的充分证据。 |
| Jenkins 只有 exit code 1 | 看上传/部署脚本新增的阶段和行号，再查下列日志；避免开启会打印凭据的全量 shell trace。 |

```bash
docker logs --tail=400 yudao-sit-backend-backend-1
docker inspect yudao-sit-backend-backend-1 \
  --format '状态={{.State.Status}} 退出码={{.State.ExitCode}} OOM={{.State.OOMKilled}} 错误={{.State.Error}}'
docker inspect yudao-sit-backend-backend-1 --format '{{json .State.Health}}'
```

容器已停止也能看日志。分享日志前遮掉密码、令牌等凭据。
