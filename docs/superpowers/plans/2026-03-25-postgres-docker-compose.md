# PostgreSQL Docker Compose Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在仓库根目录新增一个可直接启动 PostgreSQL 16 的 docker-compose.yml，并确保配置可通过语法校验。

**Architecture:** 使用单服务 compose 配置定义一个本地开发用 PostgreSQL 实例，依赖官方 postgres:16 镜像，并通过命名卷持久化数据库数据。配置保持最小化，只包含本地开发所需的端口映射、基础初始化变量和自动重启策略。

**Tech Stack:** Docker Compose, PostgreSQL 16

---

## Chunk 1: Compose 配置落地

### Task 1: 新增 docker-compose.yml

**Files:**
- Create: `docker-compose.yml`
- Reference: `docs/plans/2026-03-25-postgres-docker-compose-design.md`

- [ ] **Step 1: 写入 compose 配置**

```yaml
services:
  postgres:
    image: postgres:16
    container_name: postgres16
    restart: unless-stopped
    environment:
      POSTGRES_USER: app
      POSTGRES_PASSWORD: app123456
      POSTGRES_DB: app_db
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data

volumes:
  pgdata:
```

- [ ] **Step 2: 运行 compose 语法校验**

Run: `docker compose config`
Expected: 输出规范化后的 compose 配置，命令退出码为 0。

- [ ] **Step 3: 记录使用方式**

Run: `docker compose up -d`
Expected: 本地环境成功拉起 PostgreSQL 容器。

- [ ] **Step 4: 验证数据库日志**

Run: `docker logs -f postgres16`
Expected: 日志中出现 `database system is ready to accept connections`。

- [ ] **Step 5: 提交**

```bash
git add docker-compose.yml docs/plans/2026-03-25-postgres-docker-compose-design.md docs/superpowers/plans/2026-03-25-postgres-docker-compose.md
git commit -m "新增 PostgreSQL Docker Compose 配置"
```

Plan complete and saved to `docs/superpowers/plans/2026-03-25-postgres-docker-compose.md`. Ready to execute?