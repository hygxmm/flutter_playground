# server 第二阶段应用层与鉴权收口实施计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在不改变现有接口行为的前提下，为 `auth` 和 `chat_room` 补齐应用层 service，并统一 HTTP/WS 的用户鉴权入口，降低 handler 与底层状态实现的耦合。

**Architecture:** 本阶段先不引入数据库和复杂 repository trait，而是在现有 `state` 之上增加轻量 `service` 层。`auth::service` 统一负责验证码生成、登录、Token 鉴权和当前用户解析；`chat_room::service` 统一负责连接注册、鉴权成功/失败响应、心跳回复和广播消息。handler 退回协议编排角色，状态容器继续保留在 `state` 中，作为下一阶段抽象 repository 前的过渡层。

**Tech Stack:** Rust、axum、tokio、serde、jsonwebtoken、rand、tower、tokio-tungstenite

---

### Task 1: 为 `auth service` 建立测试与应用层

**Files:**
- Create: `server/src/auth/service.rs`
- Modify: `server/src/auth/mod.rs`
- Modify: `server/src/app.rs`
- Create: `server/tests/auth_service.rs`

- [ ] **Step 1: 先写 `auth service` 失败测试**

覆盖：

- 空手机号请求验证码返回参数错误
- 正确验证码登录返回 `user_id` 和可解码 token
- 有效 token 能解析回当前用户

- [ ] **Step 2: 运行 `auth service` 测试并确认失败**

Run: `cd server && cargo test --test auth_service`

Expected:

- 因 `service.rs` 尚不存在或接口未实现而失败

- [ ] **Step 3: 实现 `AuthService`**

要求：

- 统一验证码生成
- 统一登录流程
- 统一 token -> user 解析
- 统一 `Authorization` 头解析
- 定义应用层错误枚举，供 handler 映射状态码

- [ ] **Step 4: 让 HTTP handler 改为依赖 `AuthService`**

目标：

- `auth/handlers.rs` 不再直接读写底层状态容器
- `auth/handlers.rs` 不再自己拼装 JWT 校验流程

### Task 2: 为 `chat_room service` 建立测试与应用层

**Files:**
- Create: `server/src/chat_room/service.rs`
- Modify: `server/src/chat_room/mod.rs`
- Modify: `server/src/chat_room/handler.rs`
- Modify: `server/src/app.rs`
- Create: `server/tests/chat_room_service.rs`

- [ ] **Step 1: 先写 `chat_room service` 失败测试**

覆盖：

- 连接注册后可收到 `AUTH_OK`
- 广播消息时 payload 结构正确
- 空白聊天消息被忽略

- [ ] **Step 2: 运行 `chat_room service` 测试并确认失败**

Run: `cd server && cargo test --test chat_room_service`

Expected:

- 因 `service.rs` 未实现而失败

- [ ] **Step 3: 实现 `ChatRoomService`**

要求：

- 注册连接
- 发送鉴权成功/失败消息
- 发送 `PONG`
- 广播聊天消息
- 连接移除

- [ ] **Step 4: 让聊天室 handler 只保留连接状态机与协议编排**

目标：

- handler 不再直接操作 `ChatRoomState`
- handler 通过 `AuthService` 完成 token 鉴权
- HTTP 与 WS 共享同一套“token -> 当前用户”能力

### Task 3: 完成阶段二首批验证与文档同步

**Files:**
- Modify: `tasks/todo.md`
- Modify: `discuss/2026-03-25-server-architecture-review.md`

- [ ] **Step 1: 运行后端验证**

Run:

- `cd server && cargo fmt --all`
- `cd server && cargo test`
- `cd server && cargo clippy --all-targets --all-features -- -D warnings`

- [ ] **Step 2: 更新阶段二进度记录**

记录：

- 已完成 `auth service`
- 已完成统一鉴权收口
- 已完成 `chat_room service`

## 完成标准

- HTTP 与 WS 共享 `AuthService` 的 token 鉴权能力
- `auth/handlers.rs` 与 `chat_room/handler.rs` 不直接操作底层认证细节
- `chat_room/handler.rs` 的职责缩减到协议状态机
- 全量测试和 `clippy` 通过
