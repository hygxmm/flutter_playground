# server 第一阶段结构收敛实施计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在不改变现有 API 行为和测试结果的前提下，将 `server` 收敛为“纯装配入口 + feature 自管路由”的模块化单体结构，为后续分层重构打基础。

**Architecture:** 本阶段不引入数据库、不改变协议、不调整业务规则，只做结构性收敛。核心思路是把 `app.rs` 中的业务处理迁移到独立 feature 模块，让 `app.rs` 只保留 `AppState`、依赖装配和 `Router::merge`，同时为后续 `service`、`repository` 和统一鉴权收口预留稳定位置。

**Tech Stack:** Rust、axum、tokio、serde、tower、http-body-util、tokio-tungstenite

---

### Task 1: 为结构收敛建立回归保护

**Files:**
- Modify: `server/tests/version_api.rs`
- Modify: `server/tests/update_api.rs`
- Modify: `server/tests/auth_api.rs`
- Modify: `server/tests/websocket_api.rs`
- Modify: `server/tests/chat_room_ws.rs`

- [ ] **Step 1: 检查并补充最小路由回归点**

目标：

- 确认 `/v`、`/conversation`、`/app/update`、`/ws`、`/chat_room/ws`、`/auth/sms`、`/auth/login`、`/user/profile` 都已有可覆盖的测试入口
- 如发现仅通过间接路径覆盖的接口，补一个直接回归断言

- [ ] **Step 2: 先运行当前后端全量测试并记录基线**

Run: `cd server && cargo test`

Expected:

- 当前测试全部通过，作为结构收敛的回归基线

- [ ] **Step 3: 运行静态检查确认基线干净**

Run: `cd server && cargo clippy --all-targets --all-features -- -D warnings`

Expected:

- 无告警，无需在结构调整前先处理其他技术债

### Task 2: 将 conversation 从 `app.rs` 拆为独立 feature

**Files:**
- Create: `server/src/conversation/mod.rs`
- Create: `server/src/conversation/router.rs`
- Create: `server/src/conversation/handlers.rs`
- Create: `server/src/conversation/models.rs`
- Modify: `server/src/app.rs`
- Modify: `server/src/lib.rs`
- Test: `server/tests/version_api.rs`

- [ ] **Step 1: 先为 conversation 模块建立最小骨架**

要求：

- `mod.rs` 导出 `router`、`handlers`、`models`
- `router.rs` 只负责导出 `router() -> Router<AppState>` 或等价形式
- `handlers.rs` 承载 `get_conversations`
- `models.rs` 定义 `ConversationItem`

- [ ] **Step 2: 将 `build_mock_conversations` 和数据模型迁出 `app.rs`**

要求：

- 保持 JSON 字段名不变
- 保持当前 20 条 mock 数据逻辑不变
- 不修改现有测试断言值

- [ ] **Step 3: 在 `app.rs` 中改为挂载 conversation 路由**

目标：

- 删除 `app.rs` 中的会话业务处理函数
- 保留 `AppState`、`app()`、`app_with_state()` 和路由装配职责

- [ ] **Step 4: 单跑版本与会话测试确认无回归**

Run: `cd server && cargo test --test version_api`

Expected:

- `/v` 与 `/conversation` 相关测试全部通过

### Task 3: 让 `auth` 模块自管理路由

**Files:**
- Create: `server/src/auth/router.rs`
- Modify: `server/src/auth/mod.rs`
- Modify: `server/src/app.rs`
- Test: `server/tests/auth_api.rs`

- [ ] **Step 1: 为 `auth` 增加 `router.rs`**

要求：

- 在 `auth/router.rs` 中定义并导出认证相关路由
- 仅挂载：
  - `POST /auth/sms`
  - `POST /auth/login`
  - `GET /user/profile`

- [ ] **Step 2: 更新 `auth/mod.rs` 导出路由入口**

目标：

- 外部模块不再需要知道具体 handler 名称来装配路由
- `app.rs` 通过 `auth::router()` 或等价接口接入

- [ ] **Step 3: 从 `app.rs` 移除认证 handler 级别依赖**

要求：

- `app.rs` 不直接 `use auth::handlers::*`
- 只保留状态注入和模块路由合并

- [ ] **Step 4: 单跑认证相关测试**

Run: `cd server && cargo test --test auth_api --test auth_jwt --test auth_state`

Expected:

- 认证 API、JWT 和状态测试全部通过

### Task 4: 让 `update` 模块自管理路由与 handler

**Files:**
- Create: `server/src/update/router.rs`
- Create: `server/src/update/handlers.rs`
- Modify: `server/src/update/mod.rs`
- Modify: `server/src/app.rs`
- Test: `server/tests/update_api.rs`

- [ ] **Step 1: 将 `/app/update` handler 从 `app.rs` 迁入 `update`**

要求：

- `handlers.rs` 只负责 Query 解析与响应包装
- `service.rs` 继续保留 `resolve_update_response`
- 不改变查询参数名与返回结构

- [ ] **Step 2: 为 `update` 增加 `router.rs`**

目标：

- `update::router()` 独立挂载 `/app/update`
- `app.rs` 不再直接处理更新接口

- [ ] **Step 3: 单跑更新接口测试**

Run: `cd server && cargo test --test update_api`

Expected:

- 更新接口测试全部通过

### Task 5: 让 `chat_room` 模块自管理路由

**Files:**
- Create: `server/src/chat_room/router.rs`
- Modify: `server/src/chat_room/mod.rs`
- Modify: `server/src/app.rs`
- Test: `server/tests/chat_room_ws.rs`

- [ ] **Step 1: 在 `chat_room` 模块内增加 `router.rs`**

要求：

- `router.rs` 只挂载 `GET /chat_room/ws`
- 继续复用现有 `chat_room_ws_handler`

- [ ] **Step 2: 更新 `chat_room/mod.rs` 导出路由**

目标：

- `app.rs` 改为通过 feature 级接口接入聊天室路由

- [ ] **Step 3: 单跑聊天室测试**

Run: `cd server && cargo test --test chat_room_ws`

Expected:

- 鉴权、广播和连接行为测试全部通过

### Task 6: 收敛 `ws` 与系统信息接口入口

**Files:**
- Create: `server/src/system/router.rs`
- Create: `server/src/system/handlers.rs`
- Modify: `server/src/system_info.rs`
- Modify: `server/src/app.rs`
- Modify: `server/src/lib.rs`
- Test: `server/tests/version_api.rs`
- Test: `server/tests/websocket_api.rs`

- [ ] **Step 1: 新建 system 模块承接 `/v` 与 `/ws`**

要求：

- `system/handlers.rs` 承载 `get_version`
- `system/router.rs` 挂载 `/v` 与 `/ws`
- 原 `ws.rs` 可保留实现，但路由入口从 `system::router()` 暴露

- [ ] **Step 2: 从 `app.rs` 移除版本接口与 playground ws 细节**

目标：

- `app.rs` 不再直接持有 `get_version`
- `app.rs` 不再直接挂载 `/ws`

- [ ] **Step 3: 单跑系统相关测试**

Run: `cd server && cargo test --test version_api --test websocket_api`

Expected:

- 版本接口与 echo WebSocket 测试全部通过

### Task 7: 将 `app.rs` 收敛为纯装配层

**Files:**
- Modify: `server/src/app.rs`
- Modify: `server/src/lib.rs`
- Test: `server/tests/version_api.rs`
- Test: `server/tests/update_api.rs`
- Test: `server/tests/auth_api.rs`
- Test: `server/tests/websocket_api.rs`
- Test: `server/tests/chat_room_ws.rs`

- [ ] **Step 1: 重构 `app.rs` 的 import 和路由装配**

完成后 `app.rs` 应只保留：

- `AppState`
- `FromRef<AppState>` 实现
- `app()` 与 `app_with_state()`
- feature 路由 `merge`

- [ ] **Step 2: 清理已迁出的内部辅助函数和模型**

要求：

- 删除 `app.rs` 中已不再使用的 handler、model、mock builder
- 保持文件职责单一

- [ ] **Step 3: 确认 `server/src/lib.rs` 导出结构清晰**

目标：

- 对外导出 `app`
- 导出新模块：`conversation`、`system`
- 不暴露不必要的内部装配细节

- [ ] **Step 4: 运行后端全量测试**

Run: `cd server && cargo test`

Expected:

- 全部测试通过，无行为回归

- [ ] **Step 5: 运行格式化与静态检查**

Run:

- `cd server && cargo fmt --all`
- `cd server && cargo clippy --all-targets --all-features -- -D warnings`

Expected:

- 格式化完成
- 无 clippy 告警

### Task 8: 为第二阶段分层重构写交接说明

**Files:**
- Modify: `discuss/2026-03-25-server-architecture-review.md`
- Modify: `tasks/todo.md`

- [ ] **Step 1: 在评审文档中补充阶段一落地结果**

记录：

- 已完成的结构收敛范围
- 当前仍保留的技术债
- 阶段二准备拆分的模块边界

- [ ] **Step 2: 在 `tasks/todo.md` 中更新阶段一完成状态**

目标：

- 可跨会话继续推进
- 让后续实施者可以直接接手阶段二

## 验证清单

- [ ] `cd server && cargo test`
- [ ] `cd server && cargo fmt --all`
- [ ] `cd server && cargo clippy --all-targets --all-features -- -D warnings`

## 完成标准

- `app.rs` 成为纯装配层
- `conversation`、`auth`、`update`、`chat_room`、`system` 均通过 feature 路由接入
- 所有现有接口路径、请求参数和响应结构保持不变
- 所有现有测试通过
- 未提前引入数据库、复杂配置中心或微服务拆分
