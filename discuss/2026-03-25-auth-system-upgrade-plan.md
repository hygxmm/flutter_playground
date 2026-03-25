# 认证系统升级实施计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将认证系统从内存态升级为 PostgreSQL 持久化，新增密码登录、首次设密、改密能力，并在登录成功后返回 `must_set_password` 供客户端强制引导。

**Architecture:** 后端继续以 `AuthService` 作为统一认证入口，但把短信验证码、手机号身份、密码凭据迁移到 PostgreSQL 仓储层。客户端在现有短信登录流基础上扩展密码登录与设密状态机，同时用 `must_set_password` 和 `has_password` 统一拦截登录后与冷启动恢复路径。

**Tech Stack:** Rust、axum、tokio、serde、jsonwebtoken、sqlx、PostgreSQL、Flutter、Dio、SharedPreferences

---

### Task 1: 引入 PostgreSQL 配置与依赖骨架

**Files:**
- Modify: `server/Cargo.toml`
- Modify: `server/src/config.rs`
- Modify: `server/src/app.rs`
- Modify: `server/src/main.rs`
- Modify: `server/src/lib.rs`
- Create: `server/src/db/mod.rs`

- [ ] **Step 1: 在 `server/Cargo.toml` 添加最小依赖**

新增：

- `sqlx`，启用 `runtime-tokio-rustls`、`postgres`、`uuid`、`chrono`
- `uuid`
- `chrono`
- 一个密码哈希库，优先 `argon2`

- [ ] **Step 2: 在 `server/src/config.rs` 增加数据库配置**

要求：

- 新增 `database_url`
- 默认值使用本地调试库：
  - `postgres://app:app123456@localhost:5432/app_db`
- 保持 `port`、`jwt_secret` 现有行为不变

- [ ] **Step 3: 新建 `server/src/db/mod.rs` 封装连接池类型**

要求：

- 暴露 PostgreSQL 连接池类型别名或初始化方法
- 只做装配，不混入业务逻辑

- [ ] **Step 4: 在 `server/src/app.rs` 与 `server/src/main.rs` 接入连接池**

要求：

- `AppState` 增加数据库连接池
- `main.rs` 启动时初始化连接池并注入

- [ ] **Step 5: 运行编译检查**

Run: `cd server && cargo check`
Expected: 编译通过，哪怕认证仓储尚未接入

### Task 2: 建立认证数据库迁移与数据模型

**Files:**
- Create: `server/migrations/0001_auth_schema.sql`
- Create: `server/src/auth/persistence/mod.rs`
- Create: `server/src/auth/persistence/models.rs`
- Test: `server/tests/auth_repository.rs`

- [ ] **Step 1: 先写迁移文件**

创建表：

- `users`
- `auth_identities`
- `password_credentials`
- `sms_codes`

- [ ] **Step 2: 在迁移里写约束与索引**

至少包含：

- `auth_identities(identity_type, identity_key_normalized)` 唯一索引
- `password_credentials(user_id)` 主键
- `sms_codes(phone)` 索引

- [ ] **Step 3: 定义持久化层数据结构**

要求：

- Rust 结构体与数据库表一一对应
- 不把 HTTP 请求/响应模型混入持久化模型

- [ ] **Step 4: 补充仓储层测试骨架**

测试点：

- 可创建用户与手机号 identity
- 同手机号不可重复创建 identity

- [ ] **Step 5: 运行数据库迁移并验证**

Run: `cd server && DATABASE_URL=postgres://app:app123456@localhost:5432/app_db sqlx migrate run`
Expected: 迁移执行成功

### Task 3: 用仓储层替换内存态验证码与用户查询

**Files:**
- Modify: `server/src/auth/mod.rs`
- Modify: `server/src/auth/models.rs`
- Modify: `server/src/auth/service.rs`
- Modify: `server/src/auth/handlers.rs`
- Modify: `server/src/auth/state.rs`
- Create: `server/src/auth/repository.rs`
- Test: `server/tests/auth_service.rs`
- Test: `server/tests/auth_api.rs`

- [ ] **Step 1: 先写失败测试，描述验证码登录的数据库行为**

新增测试点：

- 验证码登录首次创建用户
- 同手机号重复登录复用同一用户
- 登录响应包含 `must_set_password`

- [ ] **Step 2: 在 `server/src/auth/repository.rs` 实现数据库查询接口**

至少包含：

- 保存验证码
- 获取最近未消费验证码
- 按手机号查 identity
- 创建用户与手机号 identity
- 按用户 ID 查询用户

- [ ] **Step 3: 在 `AuthService` 中把内存读写替换为数据库调用**

要求：

- `issue_sms_code` 写数据库
- `login_with_sms_code` 校验数据库验证码
- 成功后消费验证码
- 首次登录自动建用户与手机号 identity

- [ ] **Step 4: 收口 `must_set_password` 计算**

要求：

- 若用户无密码凭据，返回 `true`
- 若已有密码凭据，返回 `false`

- [ ] **Step 5: 运行认证测试**

Run: `cd server && cargo test --test auth_service --test auth_api`
Expected: 验证码登录链路通过，旧内存态相关测试按计划更新或删除

### Task 4: 实现密码哈希、首次设密与改密

**Files:**
- Modify: `server/src/auth/models.rs`
- Modify: `server/src/auth/service.rs`
- Modify: `server/src/auth/handlers.rs`
- Modify: `server/src/auth/router.rs`
- Create: `server/src/auth/password.rs`
- Test: `server/tests/auth_api.rs`
- Test: `server/tests/auth_service.rs`

- [ ] **Step 1: 为设密与改密接口写失败测试**

测试点：

- 首次设密成功
- 重复首次设密返回 `409`
- 改密成功
- 当前密码错误时改密失败

- [ ] **Step 2: 在 `server/src/auth/password.rs` 封装密码规则与哈希逻辑**

要求：

- 校验 8 到 32 位
- 必须包含字母和数字
- 提供 `hash_password`、`verify_password`

- [ ] **Step 3: 在 `AuthService` 实现设密与改密方法**

至少包含：

- `set_password`
- `change_password`
- 必要的冲突与鉴权错误映射

- [ ] **Step 4: 在 `router` 与 `handlers` 暴露新接口**

新增：

- `POST /auth/password/set`
- `POST /auth/password/change`

- [ ] **Step 5: 运行针对性测试**

Run: `cd server && cargo test auth_password -- --nocapture`
Expected: 新增密码能力测试通过

### Task 5: 实现密码登录与资料接口扩展

**Files:**
- Modify: `server/src/auth/models.rs`
- Modify: `server/src/auth/service.rs`
- Modify: `server/src/auth/handlers.rs`
- Modify: `server/src/auth/router.rs`
- Test: `server/tests/auth_api.rs`

- [ ] **Step 1: 先写密码登录测试**

测试点：

- 已设密码用户可通过手机号 + 密码登录
- 错误密码返回 `401`
- 无密码账号密码登录失败

- [ ] **Step 2: 扩展登录请求与响应模型**

要求：

- `POST /auth/login` 支持 `login_type`
- 响应统一包含 `must_set_password`

- [ ] **Step 3: 新增 `POST /auth/password/login` 处理器**

要求：

- 通过手机号 identity 找用户
- 校验密码哈希
- 签发 JWT

- [ ] **Step 4: 为 `GET /user/profile` 增加 `has_password`**

要求：

- 保持现有字段兼容
- 让冷启动恢复可判断是否需要设密

- [ ] **Step 5: 跑后端全量测试**

Run: `cd server && cargo test`
Expected: 认证相关旧测试更新后全部通过

### Task 6: 扩展 Flutter 认证数据模型与仓储接口

**Files:**
- Modify: `client/playground_app/lib/scenes/auth/entities/auth_login_result.dart`
- Modify: `client/playground_app/lib/scenes/auth/entities/auth_user_profile.dart`
- Modify: `client/playground_app/lib/scenes/auth/network/auth_api.dart`
- Modify: `client/playground_app/lib/scenes/auth/repositories/auth_repository.dart`
- Create: `client/playground_app/lib/scenes/auth/entities/auth_password_login_request.dart`
- Test: `client/playground_app/test/scenes/auth/entities/auth_login_result_test.dart`
- Test: `client/playground_app/test/scenes/auth/entities/auth_user_profile_test.dart`
- Test: `client/playground_app/test/scenes/auth/network/auth_api_test.dart`
- Test: `client/playground_app/test/scenes/auth/repositories/auth_repository_test.dart`

- [ ] **Step 1: 先写失败测试，描述新增字段解析**

测试点：

- `mustSetPassword`
- `hasPassword`

- [ ] **Step 2: 扩展接口客户端**

新增：

- 密码登录请求
- 首次设密请求
- 改密请求

- [ ] **Step 3: 扩展仓储接口**

新增：

- `loginWithPassword`
- `setPassword`
- `changePassword`

- [ ] **Step 4: 保持现有 token 持久化逻辑**

要求：

- 登录成功后仍存 token
- 资料拉取失败时仍清 token

- [ ] **Step 5: 运行认证数据层测试**

Run: `cd client/playground_app && flutter test test/scenes/auth/entities test/scenes/auth/network test/scenes/auth/repositories`
Expected: 数据模型、网络层、仓储层通过

### Task 7: 改造客户端状态机，增加设密强引导

**Files:**
- Modify: `client/playground_app/lib/scenes/auth/controller/auth_view_state.dart`
- Modify: `client/playground_app/lib/scenes/auth/controller/auth_controller.dart`
- Modify: `client/playground_app/lib/scenes/auth/page/auth_page.dart`
- Modify: `client/playground_app/lib/scenes/im_playground/controller/im_playground_view_state.dart`
- Modify: `client/playground_app/lib/scenes/im_playground/controller/im_playground_controller.dart`
- Modify: `client/playground_app/lib/scenes/im_playground/page/im_playground_page.dart`
- Create: `client/playground_app/lib/scenes/auth/widgets/auth_set_password_view.dart`
- Create: `client/playground_app/lib/scenes/auth/widgets/auth_password_login_view.dart`
- Test: `client/playground_app/test/scenes/auth/controller/auth_controller_test.dart`
- Test: `client/playground_app/test/scenes/auth/page/auth_page_test.dart`
- Test: `client/playground_app/test/scenes/im_playground/controller/im_playground_controller_test.dart`

- [ ] **Step 1: 先写状态机失败测试**

测试点：

- 验证码登录返回 `mustSetPassword=true` 时进入设密态
- 冷启动恢复 `hasPassword=false` 时进入设密态
- 设密成功后进入正式登录态

- [ ] **Step 2: 在视图状态中新增设密阶段**

要求：

- 保持现有登录态与资料态结构清晰
- 不把短信登录、密码登录、设密混成一坨布尔值

- [ ] **Step 3: 在控制器中收口登录后分流**

要求：

- 验证码登录与密码登录共用“登录成功后状态判断”
- 初始化恢复也走同一套分流逻辑

- [ ] **Step 4: 新增密码登录与设密页面组件**

要求：

- 字段校验与服务端规则一致
- 错误提示明确

- [ ] **Step 5: 运行页面与控制器测试**

Run: `cd client/playground_app && flutter test test/scenes/auth/controller test/scenes/auth/page test/scenes/im_playground`
Expected: 设密引导与密码登录流转通过

### Task 8: 补齐文档、任务记录与全量验证

**Files:**
- Modify: `tasks/todo.md`
- Modify: `docs/develop/client-playground.md`
- Optional Modify: `docs/develop/` 下与认证约定相关文档

- [ ] **Step 1: 更新任务清单**

要求：

- 记录本次认证升级任务、当前进度与验证结果

- [ ] **Step 2: 更新开发文档**

至少说明：

- 新认证接口
- 本地数据库依赖
- 需要设置的环境变量

- [ ] **Step 3: 跑后端格式化与静态检查**

Run: `cd server && cargo fmt --all && cargo clippy --all-targets --all-features -- -D warnings`
Expected: 通过

- [ ] **Step 4: 跑前端格式化、静态检查与测试**

Run: `cd client/playground_app && dart format lib test && flutter analyze && flutter test`
Expected: 通过

- [ ] **Step 5: 记录验证结果**

要求：

- 把实际执行过的命令写回 `tasks/todo.md`
