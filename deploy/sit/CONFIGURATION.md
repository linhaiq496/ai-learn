# 三项目配置文件路径索引

更新时间：2026-11-10。远程路径均指 Linux 服务器，Windows 路径指当前本地仓库。远程配置由部署账号维护，含密码的文件不提交 Git。本文只整理路径和修改生效方式，不修改运行中的服务。

## 1. 服务器上直接维护的配置

| 配置用途 | 远程服务器完整路径 | 来源及修改后如何生效 |
| --- | --- | --- |
| H5 Nginx 站点 | `/etc/nginx/conf.d/yudao-sit-h5.conf` | 本地 H5 仓库 deploy/sit/nginx.conf；手动同步后检查并 reload Nginx |
| 后台 Nginx 站点 | `/etc/nginx/conf.d/yudao-sit-admin.conf` | 本地后台仓库 deploy/sit/nginx.conf；手动同步后检查并 reload Nginx |
| Nginx 全局配置 | `/etc/nginx/nginx.conf`（常见安装默认路径，以 nginx -T 输出为准） | 当前两个站点独立配置，日常迭代无需覆盖全局文件 |
| 后端数据库、Redis、访问域名等运行参数 | `/srv/yudao-sit/backend/config/runtime.env` | 模板为后端 deploy/sit/runtime.env.example；改后重新发布后端，或按已部署版本重建容器 |
| 后端额外 Spring 配置，可选 | `/srv/yudao-sit/backend/config/application-sit.yaml` | 手动创建的服务器覆盖配置；容器内对应 /config/application-sit.yaml，改后重新启动或发布后端 |
| 独立 MySQL、Redis 服务定义 | `/srv/yudao-sit/infrastructure/data-compose.yaml` | 服务器手动创建，完整模板见基础服务初始化文档；修改后 Compose up -d 应用到对应服务 |
| MySQL 初始化 root 密码 | `/srv/yudao-sit/infrastructure/.env` | 服务器生成；仅修改此文件不会更改已初始化数据库的真实密码 |
| Redis 服务配置与密码 | `/srv/yudao-sit/infrastructure/redis.conf` | 包含 requirepass、持久化和内存参数；改后重启 Redis，密码变更同步 runtime.env，再重新发布后端 |
| 一次性 SQL 初始化脚本 | `/srv/yudao-sit/db-init/deploy/sit/init-database.sh` | 从本地后端上传，只在新数据库初始化时执行 |
| 一次性 SQL 文件目录 | `/srv/yudao-sit/db-init/sql/mysql/` | 上传完整目录，不是只上传 ruoyi-vue-pro.sql；已有环境不重复导入 |

runtime.env 使用权限 600，部署账号须可读。redis.conf 使用 root:镜像内Redis组、640，容器 Redis 用户须可读。具体设置命令见 [基础服务初始化](INFRASTRUCTURE.md)。

runtime.env 在创建容器时注入环境变量；修改后仅 docker restart 不会更新注入值，应重新发布或重建后端。已有额外 application-sit.yaml 时，也要检查同名配置是否影响预期值。

## 2. 本地 H5 项目配置

仓库根目录：`D:\Project\yudao-template-project-min-font`。

| 本地完整路径 | 用途 | 服务器对应位置及生效方式 |
| --- | --- | --- |
| `D:\Project\yudao-template-project-min-font\Jenkinsfile` | Node 工具、构建参数、SSH 发布及公共锁 | Jenkins 从 sit 分支读取，提交并推送后下一次任务执行生效 |
| `D:\Project\yudao-template-project-min-font\.env.sit` | SIT API、WebSocket、静态图片等构建配置 | 编译进 H5 产物，修改后重新构建发布，无需把 .env.sit 放到 Nginx 目录 |
| `D:\Project\yudao-template-project-min-font\vite.config.js` | Vite 构建和版本资源路径 | 修改后重新构建发布 |
| `D:\Project\yudao-template-project-min-font\manifest.json` | uni-app 平台与 H5 路由等配置 | 修改后重新构建发布 |
| `D:\Project\yudao-template-project-min-font\pages.json` | 页面和页面导航配置 | 修改后重新构建发布 |
| `D:\Project\yudao-template-project-min-font\package.json` | 构建命令、依赖和 pnpm 版本 | 与 pnpm-lock.yaml 一起维护，修改后重新构建 |
| `D:\Project\yudao-template-project-min-font\pnpm-workspace.yaml` | pnpm 工作区及依赖构建允许列表 | Jenkins 安装依赖时读取 |
| `D:\Project\yudao-template-project-min-font\scripts\build-h5.cjs` | H5 CLI 构建入口 | Jenkins 调用 pnpm build:h5 时读取 |
| `D:\Project\yudao-template-project-min-font\deploy\sit\nginx.conf` | H5 18087 站点、接口及图片代理 | 手动同步到 /etc/nginx/conf.d/yudao-sit-h5.conf，检查并 reload |
| `D:\Project\yudao-template-project-min-font\deploy\sit\transfer.sh` | 上传归档和执行发布 | Jenkins 读取，上传文件位于 /srv/yudao-sit/h5/incoming/版本号/ |
| `D:\Project\yudao-template-project-min-font\deploy\sit\publish.sh` | 静态版本切换、回退 | /srv/yudao-sit/h5/incoming/版本号/deploy/sit/publish.sh |
| `D:\Project\yudao-template-project-min-font\deploy\sit\check-http.sh` | 发布后的 HTTP 检查 | /srv/yudao-sit/h5/incoming/版本号/deploy/sit/check-http.sh |

H5 本地 .env 不作为 SIT 配置替代品。当前 .env.sit 的演示图片代理还要求远程 H5 Nginx 已配置 /demo-assets/，详见 [H5 发布说明](../../../yudao-template-project-min-font/deploy/sit/README.md)。

## 3. 本地后台项目配置

仓库根目录：`D:\Project\my-awesome-font-project`；发布应用为 apps/web-antd。

| 本地完整路径 | 用途 | 服务器对应位置及生效方式 |
| --- | --- | --- |
| `D:\Project\my-awesome-font-project\Jenkinsfile` | Node 工具、SIT 构建、预览地址、SSH 发布 | Jenkins 从 sit 分支读取，推送后下一次任务生效 |
| `D:\Project\my-awesome-font-project\apps\web-antd\.env.sit` | /admin-api、history 路由、根路径及 API 加密开关 | 参与构建，修改后重新发布；不用上传为服务器 env 文件 |
| `D:\Project\my-awesome-font-project\apps\web-antd\vite.config.ts` | 版本资源路径等构建配置 | 修改后重新构建发布 |
| `D:\Project\my-awesome-font-project\apps\web-antd\src\router\index.ts` | Vue Router 初始化 | 修改后重新构建发布 |
| `D:\Project\my-awesome-font-project\apps\web-antd\src\preferences.ts` | 后台界面偏好配置 | 修改后重新构建发布 |
| `D:\Project\my-awesome-font-project\package.json` | 工作区命令和 pnpm 版本 | 与根目录 pnpm-lock.yaml 一起维护 |
| `D:\Project\my-awesome-font-project\apps\web-antd\package.json` | 后台 build:sit 脚本等 | 修改后 Jenkins 下次构建读取 |
| `D:\Project\my-awesome-font-project\deploy\sit\nginx.conf` | 后台 18086 站点和接口代理 | 手动同步到 /etc/nginx/conf.d/yudao-sit-admin.conf，检查并 reload |
| `D:\Project\my-awesome-font-project\deploy\sit\transfer.sh` | 上传归档和执行发布 | 上传目录 /srv/yudao-sit/admin/incoming/版本号/ |
| `D:\Project\my-awesome-font-project\deploy\sit\publish.sh` | 静态版本切换、回退 | /srv/yudao-sit/admin/incoming/版本号/deploy/sit/publish.sh |
| `D:\Project\my-awesome-font-project\deploy\sit\check-http.sh` | 发布后的 HTTP 检查 | /srv/yudao-sit/admin/incoming/版本号/deploy/sit/check-http.sh |

后台构建生成的运行配置 JS 位于 /srv/yudao-sit/admin/current/ 下，名称含构建标识，不应手工修改作为持久配置；更新源配置后重新构建发布。

## 4. 本地后端配置与版本文件

仓库根目录：`D:\Project\yudao-template-project`。

| 本地完整路径 | 用途 | 服务器对应位置及生效方式 |
| --- | --- | --- |
| `D:\Project\yudao-template-project\Jenkinsfile` | JDK、Maven、构建与 SSH 发布 | Jenkins 从 sit 分支读取 |
| `D:\Project\yudao-template-project\pom.xml` | 聚合构建模块 | 修改后重新构建；当前不构建 IoT |
| `D:\Project\yudao-template-project\demo-server\pom.xml` | Server 加载的业务模块 | 修改后重新构建；当前不加载 IoT |
| `D:\Project\yudao-template-project\demo-server\src\main\resources\application.yaml` | Spring 公共基础配置 | 打包在 app.jar 内，修改后重新构建发布 |
| `D:\Project\yudao-template-project\demo-server\src\main\resources\application-sit.yaml` | SIT 数据源、可选地图密钥等 | 打包在 app.jar 内，修改后重新构建发布；读取 runtime.env 注入的变量 |
| `D:\Project\yudao-template-project\deploy\sit\runtime.env.example` | 服务器运行参数模板 | 首次参考创建 backend/config/runtime.env；修改模板不会自动改变已有服务器配置 |
| `D:\Project\yudao-template-project\deploy\sit\compose.yaml` | Java 运行镜像、端口、挂载和资源限制 | /srv/yudao-sit/backend/releases/版本号/compose.yaml；修改本地源文件后重新发布 |
| `D:\Project\yudao-template-project\deploy\sit\healthcheck.sh` | 后端健康检查脚本 | /srv/yudao-sit/backend/releases/版本号/healthcheck.sh，容器内 /app/healthcheck.sh |
| `D:\Project\yudao-template-project\deploy\sit\deploy.sh` | 发布和回退 | /srv/yudao-sit/backend/releases/版本号/deploy.sh |
| `D:\Project\yudao-template-project\deploy\sit\transfer.sh` | Jar 归档和 SSH 上传 | Jenkins 工作区执行，无需放进服务器 config 目录 |
| `D:\Project\yudao-template-project\deploy\sit\init-database.sh` | 新库 SQL 初始化 | /srv/yudao-sit/db-init/deploy/sit/init-database.sh |

backend/current 指向成功版本，可用 `/srv/yudao-sit/backend/current/compose.yaml` 等路径查看当前文件。当前实际运行版本也可由容器挂载路径确认；首次发布失败时可能还没有 current。历史版本有校验文件，不直接编辑 releases 下的 Jar、Compose 或健康检查脚本，修改源文件后发新版本。

backend/config 在容器内挂载为 /config；日志目录为服务器 /srv/yudao-sit/shared/backend-logs，对应容器 /app/logs；上传目录为服务器 /srv/yudao-sit/shared/uploads，对应容器 /app/uploads。这些是挂载目录，不是应写入 Git 的配置文件。

## 5. Jenkins、凭据及未知现场路径

三个 Jenkinsfile 均位于各自本地仓库根目录，GitLab 仓库中也为根目录 Jenkinsfile。任务参数、SCM、Webhook、工具名称和凭据 ID 见 [主手册](README.md)第 3 节。

SSH 私钥和 known_hosts 由 Jenkins 凭据管理注入临时文件，对应变量 SSH_KEY、SSH_KNOWN_HOSTS；不是固定的 /srv/yudao-sit 文件，不能在文档中编造固定私钥路径。Jenkins 任务实际工作区以运行日志中的 WORKSPACE 为准，缓存位于各工作区 .ci-home/，发布元数据位于 .sit-transfer/release.txt。

现有 Jenkins 自身的 Compose 文件和宿主机持久化目录尚未在本次操作中确认，不假定它们位于 /srv/yudao-sit。需要定位 Jenkins Home 的宿主机挂载时，在服务器执行：

```bash
docker inspect jenkins_server \
  --format '{{range .Mounts}}{{println .Source "->" .Destination}}{{end}}'
```

查看指向 /var/jenkins_home 的挂载；该结果不一定能确定当初启动 Jenkins 使用的 Compose 文件位置，仍以服务器部署记录为准。

## 6. 常用查看与应用命令

以下均在远程服务器执行，查看密码文件时不要把内容复制到聊天或共享日志。

```bash
# 确认实际加载的 Nginx 配置路径，不输出完整配置内容
sudo nginx -T 2>&1 | sed -n 's/^# configuration file \(.*\):$/\1/p'
# 修改后检查并重新加载站点
sudo nginx -t && sudo systemctl reload nginx
# 修改后端连接参数；保存后重新运行后端 Jenkins
nano /srv/yudao-sit/backend/config/runtime.env
# 修改 Redis 配置；密码变化后同步后端运行参数并重新发布
sudo nano /srv/yudao-sit/infrastructure/redis.conf
docker restart yudao-sit-redis
# 修改 MySQL/Redis Compose，验证后仅应用实际修改的服务
cd /srv/yudao-sit/infrastructure
docker compose --env-file .env -f data-compose.yaml config --quiet
# 示例：只应用 MySQL 服务变化，会短暂中断数据库连接
docker compose --env-file .env -f data-compose.yaml up -d --no-deps mysql
```

编辑 redis.conf 若导致文件所有者/权限变化，按基础服务文档恢复 Redis 组读权限；确认 Redis 正常后再检查后端连接。前端环境变量与 Vite 配置通过重新构建生效，Nginx 配置通过手动同步与 reload 生效，二者不要混用。
