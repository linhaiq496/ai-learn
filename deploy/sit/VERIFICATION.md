# 本地验证记录

2026-11-10 环境交接：用户已确认三个项目自动化搭建完成。当前运维方案见 [三项目 SIT 运维手册](README.md)与[基础服务初始化](INFRASTRUCTURE.md)，采用直接在 Jenkins 节点构建、前端端口 18087/18086、独立 MySQL/Redis 且 Redis 带密码、不安装 TDengine。以下内容是各次本地验证的历史记录，不表示本次文档整理重新执行了远程部署或所有业务验收。

2026-11-10：商城部署停用 IoT，移除 SIT TDengine 数据源及部署配置，初始化脚本不再导入 IoT SQL。POM XML、SIT YAML、初始化 Bash 脚本语法及 git diff --check 通过。本机无可用 Maven/JDK，Docker 引擎未启动，本次未重新打包或实际启动后端；需推送后通过 Jenkins 构建并在服务器验证。以下全模块构建记录为修改前的历史结果。

2026-11-10：后端改为节点直接 Maven 打包、传 Jar、目标主机 Compose 挂载运行。以下 2026-11-09 的镜像构建与导入验证为历史记录，不代表新流程。新流程验证见文末。

验证日期：2026-11-09。没有连接用户远程服务器、修改远程 Jenkins 或推送 GitLab。

已通过：

- H5：固定 uni-app 编译依赖，`pnpm install --frozen-lockfile`、SIT 命令行打包、peer 依赖检查通过；确认产物资源使用 `/releases/build-local-check/`，页面 routerBase 保持 `/`。
- Ant Design Vue 后台：专用 `build:sit` 打包通过；生成的运行配置 JS 使用 `/admin-api`，没有生产示例中的 `127.0.0.1:48080`；版本资源和 hash 页面路由分离。
- 后端：在 Linux 容器、3GiB 内存/禁止额外 swap、2 核 CPU、Maven 3.9.11、JDK 25 条件下，40 个模块 `clean package -DskipTests` 全部成功，生成可执行 JAR。使用 Linux 内部临时目录进行完整构建，耗时约 1 分 57 秒；实际服务器首次下载依赖和资源竞争会影响耗时，此结果不是性能保证。
- 后端实际 Dockerfile 构建成功，确认运行镜像中的 Java 25、JAR 和健康检查脚本存在且语法正确。测试镜像已删除；没有用实际数据库启动应用容器。
- 三个 Jenkinsfile 的 Groovy 解析、全部部署 Bash 脚本语法、SIT YAML 与两个 Compose 配置解析通过。未执行真实 Jenkins Declarative Pipeline 校验或任务构建。
- 使用真实 Nginx 1.28.0 容器和两个实际前端构建产物，验证首次发布、第二次发布、旧资源保留、重复版本拒绝、HTML 不缓存、版本资源长期缓存、页面路由回退、缺失 JS 返回 404、隐藏文件拒绝、HTTP 检查失败恢复入口和手动回退。
- 使用 SSH 替身运行两个实际前端 transfer.sh，验证归档、远端命令引用、传输锁、压缩包校验和及发布结果。
- 使用 Docker 命令替身运行后端 deploy.sh，验证坏包拒绝、镜像导入失败保护、容器更新失败恢复旧版本、成功发布和手动回退。

完整 `clean verify` 在 infra 模块发现 42 个已有代码生成快照断言失败：预期 Java 目录含 `cn.start.pp`，实际目录为 `cn/start/pp`。没有修改这些业务测试或快照。Jenkins 默认 `RUN_TESTS=false`，编译测试源码但跳过执行；开启后失败将阻止发布。

尚需用户在目标环境验证：服务器初始化脚本、数据库实际导入、Redis 专用逻辑库、后端真实启动与健康状态、SSH 权限、GitLab Webhook、三个真实 Jenkins 任务，以及登录、接口、上传、WebSocket 等业务联调。镜像/配置回退不会恢复数据库结构和外部配置；微信及支付待域名和真实平台参数配置后验收。

可复现部署脚本验证：后端根目录 `node deploy/sit/verify-local.cjs`。本次完整脚本验证记录位于 `.verification/1794209743851`；临时容器和卷已清理。大体积的本地临时源码/依赖归档在检查完成后删除。

## 2026-11-10 Jar 发布流程验证

- 全部后端部署 Bash 脚本语法检查通过，修改后的 Jenkinsfile Groovy 解析通过；未运行真实 Jenkins 任务。
- Docker Compose 配置解析通过（本机跳过读取远端 runtime.env）；确认 Java 25 运行镜像、Jar 只读挂载、健康检查、端口及资源限制。
- 在一次性 Linux 容器中运行更新后的 `verify-backend.sh`，使用 Docker/SSH 命令替身，验证首次发布失败停止容器、运行镜像不可用保护、启动失败及健康检查失败恢复旧版、成功发布、强制重建、Jar 损坏拒绝发布和回退、手动回退、旧 image-id 版本迁移与失败恢复。
- 运行真实后端 `transfer.sh`，验证 Jar 归档、远端命令、校验和、发布、元数据及临时文件清理，拒绝重复版本和非法主机名。该验证没有调用真实远端 Docker 或 SSH。
- 本次仅调整构建与部署编排，没有重新编译业务模块或运行业务测试。尚需在 Jenkins 执行节点安装 JDK 25 / Maven 3.9.11，验证真实 SSH、Compose 和应用启动。

可单独复现后端脚本验证（需要本机 Docker，不连接实际服务器）：

```bash
docker run --rm --mount "type=bind,source=$PWD,target=/projects/backend,readonly" -e SIT_DISPOSABLE_VERIFY=1 maven:3.9.11-eclipse-temurin-25 bash /projects/backend/deploy/sit/verify-backend.sh
```
