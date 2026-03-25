# PostgreSQL Docker Compose Design

## 目标

在仓库根目录提供一个最小可用的 docker-compose.yml，适用于 macOS + OrbStack 本地开发环境，快速启动单实例 PostgreSQL。

## 方案选择

### 方案 1：仅 PostgreSQL + 命名卷持久化

优点：
- 配置最小，启动成本最低。
- 命名卷在 macOS 的 Docker 环境中通常比宿主机目录挂载更稳定。
- 适合当前“先把数据库跑起来”的目标。

缺点：
- 默认凭据直接写在 compose 文件中，只适合本地开发。
- 没有附带管理界面和初始化脚本。

### 方案 2：PostgreSQL + .env

优点：
- 凭据与 compose 主体分离，更利于后续调整。

缺点：
- 多一个文件，增加首次使用步骤。

### 方案 3：PostgreSQL + 宿主机目录挂载

优点：
- 数据目录可见，便于直接查看。

缺点：
- 在 macOS 容器环境下权限与性能问题更多。

## 选定设计

采用方案 1。

- 文件位置：仓库根目录 docker-compose.yml
- 服务名：postgres
- 镜像：postgres:16
- 容器名：postgres16
- 端口映射：5432:5432
- 数据持久化：命名卷 pgdata
- 默认环境变量：
  - POSTGRES_USER=app
  - POSTGRES_PASSWORD=app123456
  - POSTGRES_DB=app_db
- 重启策略：unless-stopped

## 使用方式

启动：docker compose up -d

连接信息：
- Host: localhost
- Port: 5432
- Database: app_db
- Username: app
- Password: app123456

## 风险与边界

- 当前配置仅面向本地开发，不适合生产环境。
- 若本机已有服务占用 5432，需要改端口映射。
- 由于当前代理环境无法访问 OrbStack 的 Docker socket，本次只做配置文件语法校验，不执行容器启动。