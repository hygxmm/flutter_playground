# Playground 认证接口实施计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 `server/` 新增短信验证码登录、JWT 鉴权和受保护用户资料接口，使用内存状态支撑 Playground 联调。

**Architecture:** 采用一个独立的 `auth` 模块承载认证相关状态、JWT 和处理器，`app.rs` 仅负责初始化共享状态并挂载路由。验证码和用户信息保存在内存中，HTTP 接口通过 Bearer Token 完成用户身份识别。

**Tech Stack:** Rust、axum、tokio、serde、jsonwebtoken、rand、tower 测试

---

### Task 1: 补充依赖并建立认证模块骨架

**Files:**
- Modify: `server/Cargo.toml`
- Modify: `server/src/lib.rs`
- Modify: `server/src/app.rs`
- Create: `server/src/auth/mod.rs`
- Create: `server/src/auth/models.rs`
- Create: `server/src/auth/state.rs`
- Create: `server/src/auth/jwt.rs`
- Create: `server/src/auth/handlers.rs`

- [ ] **Step 1: 明确新依赖**

新增：

- `jsonwebtoken`
- `rand`
- 如实现需要的时间库，优先用标准库时间，避免无意义扩依赖

- [ ] **Step 2: 先建立模块入口和导出**

目标：

- `lib.rs` 导出 `auth`
- `auth/mod.rs` 暴露 `auth_routes()`、`AuthState` 等必要接口

- [ ] **Step 3: 在 `app.rs` 中接入共享状态和路由挂载点**

目标：

- `Router` 挂载：
  - `POST /auth/sms`
  - `POST /auth/login`
  - `GET /user/profile`
- 保留现有 `/v`、`/conversation`、`/app/update`、`/ws`

- [ ] **Step 4: 运行编译检查**

Run: `cargo check`
Expected: 编译通过，哪怕新路由处理器暂时是占位实现

### Task 2: 先写短信验证码接口测试并验证失败

**Files:**
- Create: `server/tests/auth_api.rs`

- [ ] **Step 1: 为 `/auth/sms` 写失败中的测试**

测试点：

- `POST /auth/sms` 返回 `200`
- 响应里 `code` 是 6 位数字字符串

- [ ] **Step 2: 单跑测试确认失败原因正确**

Run: `cargo test auth_api::post_auth_sms_returns_six_digit_code -- --exact`
Expected: 因路由未完成或返回结构不符而失败

### Task 3: 实现验证码生成和内存存储

**Files:**
- Modify: `server/src/auth/models.rs`
- Modify: `server/src/auth/state.rs`
- Modify: `server/src/auth/handlers.rs`

- [ ] **Step 1: 定义短信请求/响应模型**

包含：

- `SendSmsRequest`
- `SendSmsResponse`
- `SmsCodeRecord`

- [ ] **Step 2: 实现内存状态中的验证码写入和读取方法**

要求：

- 按手机号存储验证码
- 记录过期时间

- [ ] **Step 3: 实现 `/auth/sms` 处理器**

要求：

- 生成 6 位随机数
- 保存到状态
- 返回验证码

- [ ] **Step 4: 重新运行短信接口测试**

Run: `cargo test post_auth_sms_returns_six_digit_code -- --exact`
Expected: 通过

### Task 4: 先写登录测试并验证失败

**Files:**
- Modify: `server/tests/auth_api.rs`

- [ ] **Step 1: 为 `/auth/login` 成功路径写测试**

测试点：

- 先请求 `/auth/sms`
- 再用返回验证码登录
- 返回 `token` 和 `user_id`

- [ ] **Step 2: 为首次登录自动注册写测试**

测试点：

- 后续访问 `/user/profile`
- `nickname` 默认等于手机号

- [ ] **Step 3: 为错误验证码写测试**

测试点：

- 验证码错误返回 `401`

- [ ] **Step 4: 单跑新测试确认失败**

Run: `cargo test auth_api -- --nocapture`
Expected: 登录相关测试失败，失败原因是登录逻辑尚未实现

### Task 5: 实现用户自动注册与 JWT 登录

**Files:**
- Modify: `server/src/auth/models.rs`
- Modify: `server/src/auth/state.rs`
- Modify: `server/src/auth/jwt.rs`
- Modify: `server/src/auth/handlers.rs`

- [ ] **Step 1: 定义用户模型与登录请求/响应模型**

包含：

- `LoginRequest`
- `LoginResponse`
- `MockUser`
- `UserProfileResponse`

- [ ] **Step 2: 在状态层实现“按手机号查找或创建用户”**

要求：

- 首次登录自动生成 `user_id`
- 默认昵称等于手机号
- 默认头像固定

- [ ] **Step 3: 在 `jwt.rs` 实现签发与校验**

要求：

- 使用 `jsonwebtoken`
- claims 至少包含 `sub`、`phone`、`exp`
- 优先读取 `JWT_SECRET`

- [ ] **Step 4: 实现 `/auth/login` 处理器**

要求：

- 校验验证码
- 调用自动注册逻辑
- 返回 JWT 和 `user_id`

- [ ] **Step 5: 重新运行认证测试**

Run: `cargo test auth_api -- --nocapture`
Expected: 登录成功与错误验证码测试通过；若资料接口尚未完成，相关测试仍失败

### Task 6: 先写受保护资料接口测试并验证失败

**Files:**
- Modify: `server/tests/auth_api.rs`

- [ ] **Step 1: 为 `/user/profile` 成功路径写测试**

测试点：

- 带 `Authorization: Bearer <token>`
- 返回 `user_id`、`nickname`、`avatar`、`phone`

- [ ] **Step 2: 为缺失 token 写测试**

测试点：

- 返回 `401`

- [ ] **Step 3: 为非法 token 写测试**

测试点：

- 返回 `401`

- [ ] **Step 4: 单跑资料接口测试确认失败**

Run: `cargo test profile -- --nocapture`
Expected: 由于 Bearer Token 校验尚未接入而失败

### Task 7: 实现 Bearer Token 鉴权和资料接口

**Files:**
- Modify: `server/src/auth/jwt.rs`
- Modify: `server/src/auth/handlers.rs`
- Modify: `server/src/auth/mod.rs`

- [ ] **Step 1: 实现 Authorization 头解析**

要求：

- 只接受 `Bearer <token>`
- 格式错误返回 `401`

- [ ] **Step 2: 实现 `/user/profile` 处理器**

要求：

- 校验 token
- 解析 `user_id`
- 从状态返回用户资料

- [ ] **Step 3: 运行认证测试文件**

Run: `cargo test --test auth_api`
Expected: 全部认证相关测试通过

### Task 8: 全量验证与文档收尾

**Files:**
- Modify: `docs/research/project/auth_overview.md`（仅在需要补充“当前 playground 已落地接口”时）

- [ ] **Step 1: 运行后端完整测试**

Run: `cargo test`
Expected: 全部测试通过

- [ ] **Step 2: 运行格式化**

Run: `cargo fmt --all`
Expected: 无错误

- [ ] **Step 3: 再次运行完整测试，确保格式化后仍通过**

Run: `cargo test`
Expected: 全部测试通过

- [ ] **Step 4: 运行静态检查**

Run: `cargo clippy --all-targets --all-features -- -D warnings`
Expected: 无告警

- [ ] **Step 5: 记录实际实现与计划差异**

若实现中对过期时间、默认头像或错误返回体有调整，需要在最终说明中明确写出。
