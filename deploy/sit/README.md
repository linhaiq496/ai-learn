# 单机 SIT 自动发布

本地检查结果及尚需服务器验证的内容见 [验证记录](VERIFICATION.md)。

三个 GitLab 仓库各建一个普通 Jenkins Pipeline，SCM 分支固定 `*/sit`、脚本路径 `Jenkinsfile`。推送 sit 自动构建并发布，不设人工审批。H5 与 Ant Design Vue 后台用宿主机 Nginx；Java 后端用 Docker Compose。

## 目录和访问地址

```text
/srv/yudao-sit/
  h5/                  # current -> releases/版本号
  admin/               # current -> releases/版本号
  backend/             # config/runtime.env、releases/版本号、current
  infrastructure/      # MySQL、Redis 等基础服务配置
  shared/              # 日志、持久化数据
```

- H5：`http://服务器IP:18080`；后台：`http://服务器IP:18081`。
- 后端只绑定 `127.0.0.1:48080`，由两个 Nginx 站点分别代理 `/app-api/` 和 `/admin-api/`，保留路径前缀；两站点均代理 `/infra/ws`。
- 这些文件只完成部署配置，不代表已经连接或修改远程服务器。实际 IP、SSH 和 GitLab 地址需填入现有环境。

## 1. 一次性准备服务器

以下命令在目标 Linux 主机执行，先将后端仓库克隆到管理员工作目录。Ubuntu/Debian 示例：

```bash
sudo apt-get update
sudo apt-get install -y nginx openssh-server curl git openjdk-21-jre-headless
docker compose version
sudo systemctl enable --now nginx ssh
# 使用已经存在的 SSH 部署账号，例如 malonghua；脚本不会创建/重置账号。
sudo bash deploy/sit/init-server.sh malonghua
```

脚本先检查 18080、18081、48080 端口，再创建目录和 `yudao-sit-shared` Docker 网络，把现有 `bisheng-mysql`、`bisheng-redis` 连接进该网络，分别添加 `yudao-sit-mysql`、`yudao-sit-redis` 别名，不重启它们。原有网络保留。以后重建这两个容器会丢失临时网络连接，须把附加 external 网络及别名合并进它们现有 Compose 定义；不要直接覆盖毕昇 Compose。

部署账号需要 Docker 权限。管理员按现有权限策略加入 docker 组，并重新登录：

```bash
sudo usermod -aG docker malonghua
```

Docker 组具有主机管理权限；该权限仅用于目标主机上的部署账号。后端 Jenkins 构建节点不需要 Docker 权限。

### 数据库与缓存

```bash
# 先生成应用数据库密码，安全保存；初始化脚本会分别提示输入旧 MySQL root 密码和新密码。
openssl rand -hex 24
bash deploy/sit/init-database.sh
```

脚本只允许新建不存在的 `yudao_sit` 库，顺序导入基础 SQL、已启用业务模块 SQL 和 Quartz SQL，创建 `yudao_sit` 专用账号。发现已有库立即停止；不会清空或覆盖现有数据。中途失败会留下部分数据，需检查原因后由管理员决定恢复方式，不能直接反复导入。

首次默认文件存储切换到数据库示例，域名改为输入的后台访问地址，避免激活项目自带的外部存储演示配置。SIT 初期适合小文件；后台“基础设施 → 文件配置”可再调整。上传上限为单文件 16MB、请求 32MB。

检查 Redis 的实际数据库数量和使用情况（有密码则用 REDISCLI_AUTH），并向现有服务维护者确认一个未使用的逻辑库。仅 `DBSIZE=0` 不代表该库没有被其他应用预留。将确认后的索引写入 `REDIS_DATABASE`。Spring Cache 增加 `yudao-sit:` 前缀；其他业务 Redis 操作依靠专用逻辑库隔离，不承诺所有键均加前缀。不要执行 `FLUSHALL` 或对共享库执行 `FLUSHDB`。

### 商城部署不需要 TDengine

后端已停用 IoT 模块，保留模块源码；SIT 不再配置 TDengine 数据源，也不需要安装 TDengine。已有 IoT 表可以保留，不必重新导入 SQL。MySQL、Redis 仍需正常运行。

当前 runtime.env.example 对应独立 MySQL、Redis 部署：网络别名分别为 `sit-private-mysql`、`sit-private-redis`，Redis 使用 0 号库且未设置密码。如果仍采用上面的复用方案，须把地址改为 `yudao-sit-mysql`、`yudao-sit-redis`，并填写实际 Redis 库编号及密码。

服务器已有 runtime.env 时，删除其中三个 `TDENGINE_*` 配置项，尤其不要留下 `REPLACE_ME`，否则部署脚本会拒绝发布。服务器如另有 backend/config/application-sit.yaml，也需移除其中的 TDengine 数据源配置。

### 后端配置

```bash
cp deploy/sit/runtime.env.example /srv/yudao-sit/backend/config/runtime.env
chmod 600 /srv/yudao-sit/backend/config/runtime.env
```

编辑该文件，填数据库密码、Redis 索引/密码、`ADMIN_ORIGIN=http://实际IP:18081`、`H5_ORIGIN=http://实际IP:18080`；不得保留 `REPLACE_ME`。Compose 以 `env_file` 方式读取，不是可执行 shell 文件。需要额外业务参数时在 config 目录添加 `application-sit.yaml` 覆盖配置并独立备份。

现有 local/dev 配置不用于服务器。SIT 默认不开 Quartz 调度、API 加密、Swagger 或 Spring Boot Admin 注册；Actuator 仅开放 health/info，Nginx 不公开转发它们。保留 Flowable 原有首次建表行为；后续涉及表结构升级应先备份，应用回退不等于数据库回退。

### Nginx

商城交易配置接口会读取腾讯地图密钥。SIT 将其映射到可选环境变量 `TENCENT_LBS_KEY`，默认空字符串，允许不使用地图时启动；定位等地图功能需在 runtime.env 中填写有效密钥。

从两个前端仓库分别复制 `deploy/sit/nginx.conf` 为两个新增站点文件：

```bash
sudo cp /path/to/h5/deploy/sit/nginx.conf /etc/nginx/conf.d/yudao-sit-h5.conf
sudo cp /path/to/admin/deploy/sit/nginx.conf /etc/nginx/conf.d/yudao-sit-admin.conf
sudo nginx -t
sudo systemctl reload nginx
```

不要替换全局 nginx.conf 或已有站点。首次尚无 current 时返回 404 正常；首次发布后生效。按服务器防火墙/安全组规则允许测试人员访问 18080、18081，保留现有 8080/8081 和 Jenkins 18084。

## 2. Jenkins 构建节点

现有 Jenkins 容器只调度任务；后端使用标签为 `sit-builder` 的 Linux 执行节点，执行器数量 **1**，工作目录例如 `/home/malonghua/jenkins-agent`。在 Jenkins“系统管理 → 工具”中配置 JDK，名称必须为 `jdk25`，版本为 **JDK 25**；配置 Maven，名称必须为 `mvn`（沿用现有工具名称），版本建议为 **3.9.11**。流水线通过 `tools` 自动设置构建进程的 JAVA_HOME 和 PATH。Maven 可勾选自动安装；JDK 如无合适的自动安装器，请先安装到实际执行节点，再填写该节点可见的 JDK 根目录。节点路径不同时，在节点“工具位置”中覆盖。构建发生在容器内时，不能填写仅宿主机可见的安装路径。启动 Jenkins/Agent 的 Java 可以继续使用其支持的 Java 21，与项目构建 JDK 分开配置。还需 Git、Bash、tar、gzip、sha256sum、flock 和 SSH。无需给后端执行节点安装 Docker、挂载 docker.sock 或赋予 Docker 权限，也无需重建现有 Jenkins 控制器容器。

安装/确认后端任务插件：Pipeline、Git、GitLab、Credentials Binding、SSH Build Agents、Lockable Resources、Timestamper。后端已移除 Docker Pipeline 调用；如果两个前端任务仍使用 Docker 构建，其节点和 Docker Pipeline 插件需求保持不变。共用节点若已具备 Docker 权限，改用 Jar 发布不会自动撤销现有权限。

三个任务仍共用 `yudao-sit-heavy-work` 锁，覆盖构建、传输和发布。后端 Maven 直接在节点上运行，设置最大堆 2048MiB 和 JVM 可见处理器数 2；这些 JVM 参数不等同于原构建容器的 3GiB/2 核硬限制。需要硬限制时，通过专用 Agent 的 systemd/cgroup 设置 MemoryMax=3G、MemorySwapMax=0、CPUQuota=200%。构建期间仍需观察整机资源。

Java 运行时镜像仅由部署宿主机使用，首次发布前可在目标主机预拉取：

```bash
docker pull eclipse-temurin:25-jre
```

未预拉取时，部署脚本会在替换旧容器之前下载；失败则停止发布。已有镜像时不自动更新基础镜像。后续更新 Java 运行时可由管理员在宿主机主动拉取，并验证后发布。

后端默认执行 `mvn -pl demo-server -am clean package -DskipTests`，编译代码和测试源码，跳过执行测试；勾选 Jenkins `RUN_TESTS` 则执行 `clean verify`，失败停止发布。Maven 缓存位于工作区 `.ci-home/m2/repository`。当前完整测试在 infra 代码生成快照发现 42 个既有失败，预期路径 `cn.start.pp` 与实际 `cn/start/pp` 不一致，此次不修改这些业务快照。

后端流程为 **Maven 打包 → SSH 上传 Jar、校验文件与部署配置 → 宿主机 Compose 强制重建容器 → 健康检查**。每个版本独立保存 app.jar、healthcheck.sh 和 compose.yaml，固定使用 `eclipse-temurin:25-jre` 只读挂载 Jar；不再构建、导出或上传业务镜像。后端 Compose 的资源限制保持不变。两个前端的构建方式不受本次修改影响。

### 凭据

- GitLab 仓库只读凭据：用于三个仓库检出，配置在各任务 SCM 中。
- `192.168.0.188-ssh-login`：SSH Username with private key，部署账号和私钥，与前端任务共用。
- `192.168.0.188-hosts`：Secret file，包含核验过主机指纹的 known_hosts，与前端任务共用。非 22 端口使用 `[主机]:端口` 格式。不要关闭主机校验。

即便 Agent 与目标主机相同，发布仍通过目标主机 SSH，执行路径与以后迁移到独立构建机一致。

## 3. 三个 GitLab 自动发布任务

创建 `yudao-sit-backend`、`yudao-sit-h5`、`yudao-sit-admin` 三个普通 Pipeline，各自选择 Pipeline script from SCM，仓库使用各自真实 GitLab URL，分支 `*/sit`，Script Path=`Jenkinsfile`。

先把本次配置提交并推送到各仓库 sit（脚本不会代你推送）。首次手动运行以注册参数；填写 `DEPLOY_HOST`、`SSH_PORT`，两个前端均需 `PUBLIC_H5_ORIGIN`，后台用它生成商城装修预览地址。首次未填写时会失败，填好后重新构建。地址参数默认值沿用上一次设置。

各任务开启 GitLab push 触发，只包含 sit，关闭 Merge Request/tag 触发。生成每任务的 Secret Token。GitLab Webhook URL 使用 Jenkins GitLab 插件在任务界面显示的地址，通常为 `http://服务器IP:18084/project/任务名`，勾选 Push events、分支 sit、填写对应 Secret Token。确保 GitLab 能访问该地址；私网地址可能需要 GitLab 管理员允许本地网络 Webhook。

先成功发布 backend，再发布 h5/admin。后续推送哪个仓库只更新哪个项目。每次记录提交号和版本号，失败时 Jenkins 标红。

## 4. 回退、保留与验收

前端：每个版本独立目录，首页原子切换；发布后检查真实首页、缓存头、入口 JS、History 回退与缺失资源 404。验证失败恢复原入口。已打开页面保留旧版资源，刷新后获取新版。手动回退：

```bash
bash /srv/yudao-sit/h5/incoming/某次版本/deploy/sit/publish.sh rollback /srv/yudao-sit/h5 目标旧版本 '' http://127.0.0.1:18080
# 后台替换成 admin 和 18081。
```

后端：校验 Jar、Compose 和健康检查脚本的 SHA256，按版本绝对路径挂载 Jar，以 `up -d --force-recreate` 重建容器；检查健康状态、运行镜像和 Jar 挂载路径后才记录 current。失败恢复上一版 Compose 和 Jar，也兼容回退到原有 image-id 镜像版本（旧镜像必须仍存在）。单实例替换有短暂中断。手动回退请使用已更新的部署脚本：

```bash
bash /srv/yudao-sit/backend/current/deploy.sh rollback /srv/yudao-sit/backend 目标旧版本
```

业务配置在独立 config 目录，不随版本覆盖；修改前自行备份。回退不会恢复被修改的配置和数据库。

Jenkins 保留最近 15 次记录、5 次发布元数据；成功发布后清除 Jenkins 工作区中的临时 Jar 副本和传输压缩包，远端版本 Jar 保留用于回退。前端历史资源默认不自动删除，因为旧页面可能仍在使用。后端历史 Jar 按版本保留，定期检查 releases 目录占用；只清理确认不再使用、且不被 current/previous 引用的版本。迁移前的旧镜像如仍需回退应继续保留，禁止全局 prune。

验收：分别推送 sit，验证自动触发且三个构建不重叠；检查 H5 直达/刷新、后台登录/菜单、验证码、接口、上传、WebSocket；打开旧页面后发新版验证旧资源仍可用，再刷新验证新入口；演练前后端回退。微信授权和支付回调等功能待域名及平台参数可用后单独验收。

## 本地部署脚本验证

在三个仓库保持当前同级目录、两个前端均以 `RELEASE_ID=build-local-check` 完成 SIT 构建后，于后端根目录运行 `node deploy/sit/verify-local.cjs`。需要本机 Docker，以及 `nginx:1.28.0-alpine` 和 Maven 构建镜像。验证器创建独立容器和临时卷，运行真实 Nginx，检查两个实际构建产物的发布、旧资源访问、缓存、路由、失败恢复和手动回退，再用 Docker 命令替身检查后端 Jar 传输、运行镜像不可用、首次发布失败、启动及健康检查失败、坏包拒绝、新旧版本回退；使用 SSH 替身执行实际前端传输脚本，检查归档、远端命令引用、校验和及发布。结束后删除测试容器/卷，报告保存于 `.verification/时间戳`。不连接实际服务器，不代表已通过真实 Jenkins 或业务联调。
