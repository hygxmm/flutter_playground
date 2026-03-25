# 聊天室 WebSocket 与 JWT 认证整合实施计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在 `server` 与 `client/playground_app` 中打通“短信登录 -> JWT 持久化 -> WebSocket 鉴权 -> 心跳保活 -> 公共聊天室 -> 我的页退出登录”的完整 playground 链路，并输出开发汇报文档。

**Architecture:** 后端新增 `chat_room` 模块承接鉴权后的聊天室 WebSocket 协议，使用内存态在线连接集合做广播；前端新增独立整合 playground 场景，复用现有认证能力，新增聊天室连接管理与微信风格双 tab 壳层。心跳与消息收发统一走聊天室连接，不再通过旧 `heartbeat` 页面串业务。

**Tech Stack:** Rust + Axum WebSocket + Tokio；Flutter + Dio + SharedPreferences + web_socket_channel；测试使用 `tokio_tungstenite`、`flutter_test`、`http_mock_adapter`。

---

### Task 1: 后端聊天室协议与共享状态

**Files:**
- Create: `server/src/chat_room/mod.rs`
- Create: `server/src/chat_room/protocol.rs`
- Create: `server/src/chat_room/state.rs`
- Create: `server/src/chat_room/handler.rs`
- Modify: `server/src/app.rs`
- Modify: `server/src/lib.rs`

- [ ] **Step 1: 为聊天室 WebSocket 写失败测试骨架**

先新建测试文件 `server/tests/chat_room_ws.rs`，覆盖以下失败场景：

- 未发送 `AUTH` 就发送聊天消息，服务端应返回错误或直接关闭连接
- 发送非法 JWT，服务端应返回 `AUTH_FAIL`
- 发送合法 JWT，服务端应返回 `AUTH_OK`

- [ ] **Step 2: 运行后端聊天室测试，确认当前实现失败**

Run: `cd server && cargo test --test chat_room_ws`

Expected:
- 编译失败或测试失败，提示 `/chat_room/ws` 尚未存在，或聊天室协议未实现

- [ ] **Step 3: 新增聊天室模块与协议模型**

在 `server/src/chat_room/protocol.rs` 中定义最小 JSON 协议：

- 客户端消息：
  - `Auth { token }`
  - `Ping { timestamp }`
  - `ChatSend { content }`
- 服务端消息：
  - `AuthOk { user_id }`
  - `AuthFail { reason }`
  - `Pong { timestamp }`
  - `ChatMessage { message_id, user_id, nickname, content, sent_at }`
  - `SystemNotice { content }`

要求：

- 使用 `serde` 做序列化与反序列化
- 使用带 `type` 标签的枚举或等效结构，保证协议清晰
- 保持文件职责单一，不把连接逻辑写进协议文件

- [ ] **Step 4: 实现聊天室在线状态与广播能力**

在 `server/src/chat_room/state.rs` 中实现进程内在线连接集合：

- 保存已认证连接的发送句柄
- 保存连接对应的 `user_id`、`nickname`
- 提供：
  - 注册连接
  - 移除连接
  - 广播聊天消息
  - 广播系统通知

建议使用 `tokio::sync` 提供的并发容器，避免共享状态竞争。

- [ ] **Step 5: 实现 `/chat_room/ws` 处理器**

在 `server/src/chat_room/handler.rs` 中实现连接状态机：

- 连接建立后进入未认证状态
- 仅允许首个业务阶段处理 `AUTH`
- 通过现有 `auth::jwt::decode_token` 校验 JWT
- 校验成功后注册在线连接并返回 `AUTH_OK`
- 已认证状态下：
  - `PING` -> 返回 `PONG`
  - `CHAT_SEND` -> 广播 `CHAT_MESSAGE`
- 未认证收到非 `AUTH` 消息时，返回失败并关闭连接
- 连接关闭时移除在线状态

实现注意点：

- 日志消息使用中文，方便和现有后端日志风格一致
- 聊天内容先做 `trim`，空消息直接忽略或拒绝
- 不要修改旧 `/ws` 的 echo 行为

- [ ] **Step 6: 将聊天室状态接入应用路由**

在 `server/src/app.rs` 中：

- 引入共享 `AppState`，同时持有 `AuthState` 与 `ChatRoomState`
- 新增 `GET /chat_room/ws`
- 保持现有认证接口和 `/ws` 接口不变

在 `server/src/lib.rs` 中导出 `chat_room` 模块。

- [ ] **Step 7: 运行聊天室测试并补齐广播场景**

在 `server/tests/chat_room_ws.rs` 中再补一个成功场景：

- 两个合法用户连接并完成 `AUTH`
- 用户 A 发送 `CHAT_SEND`
- 用户 B 能收到 `CHAT_MESSAGE`

Run: `cd server && cargo test --test chat_room_ws`

Expected:
- 全部通过

- [ ] **Step 8: 运行后端基础格式化与回归**

Run:
- `cd server && cargo fmt --all`
- `cd server && cargo test`
- `cd server && cargo clippy --all-targets --all-features -- -D warnings`

Expected:
- 格式化无差异或已修正
- 旧 `auth`、`update`、`websocket_api` 测试不回归

### Task 2: 前端聊天室数据层与连接控制器

**Files:**
- Create: `client/playground_app/lib/scenes/chat_room/chat_room.dart`
- Create: `client/playground_app/lib/scenes/chat_room/entities/chat_room_connection_status.dart`
- Create: `client/playground_app/lib/scenes/chat_room/entities/chat_room_message.dart`
- Create: `client/playground_app/lib/scenes/chat_room/entities/chat_room_server_event.dart`
- Create: `client/playground_app/lib/scenes/chat_room/network/chat_room_api.dart`
- Create: `client/playground_app/lib/scenes/chat_room/repositories/chat_room_repository.dart`
- Create: `client/playground_app/lib/scenes/chat_room/controller/chat_room_controller.dart`
- Create: `client/playground_app/lib/scenes/chat_room/controller/chat_room_view_state.dart`
- Create: `client/playground_app/test/scenes/chat_room/repositories/chat_room_repository_test.dart`
- Create: `client/playground_app/test/scenes/chat_room/controller/chat_room_controller_test.dart`
- Modify: `client/playground_app/pubspec.yaml`（如需额外测试辅助依赖）

- [ ] **Step 1: 先写仓储层失败测试**

为 `ChatRoomRepository` 写测试，覆盖：

- 连接建立后先发送 `AUTH`
- 收到 `AUTH_OK` 后更新为已认证
- 收到 `PONG`、`CHAT_MESSAGE` 能正确转换为仓储事件
- 断线后抛出异常事件或断开事件

如果当前 `web_socket_channel` 不方便测试，可为 API session 增加抽象接口后注入 fake session。

- [ ] **Step 2: 运行仓储测试，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/chat_room/repositories/chat_room_repository_test.dart`

Expected:
- 测试失败，提示仓储或协议尚未实现

- [ ] **Step 3: 实现聊天室 WebSocket API 与仓储**

在 `chat_room/network/chat_room_api.dart` 中：

- 解析 `/chat_room/ws` 地址
- 抽象 session 打开发送与关闭能力

在 `chat_room/repositories/chat_room_repository.dart` 中：

- 建立连接后立即发送 `AUTH`
- 对服务端 JSON 协议做解析
- 对外暴露强类型事件流，而不是裸字符串

要求：

- 复用 `PlaygroundApiConfig`
- 复用 `AuthTokenStore` 读取 JWT
- 连接失败时提供清晰错误信息

- [ ] **Step 4: 先写控制器失败测试**

为 `ChatRoomController` 写测试，覆盖：

- 初始化后进入连接中/认证中状态
- 鉴权成功后可发送消息
- 收到广播消息后更新消息列表
- 手动断开与异常断开状态不同
- 异常断开会触发重连

- [ ] **Step 5: 运行控制器测试，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/chat_room/controller/chat_room_controller_test.dart`

Expected:
- 测试失败，提示控制器和状态模型尚未实现

- [ ] **Step 6: 实现聊天室控制器与状态模型**

在 `chat_room/controller` 下实现：

- 连接状态：`connecting`、`authenticating`、`connected`、`reconnecting`、`disconnected`
- 消息列表追加
- 发送中输入处理
- 心跳定时器
- 重连计时器

实现要求：

- 心跳与重连逻辑分开维护，避免一个 timer 混两种职责
- 控制器 `dispose` 时清理订阅和计时器
- 中文错误文案保持和现有 `auth`、`heartbeat` 场景一致

- [ ] **Step 7: 运行聊天室数据层测试**

Run:
- `cd client/playground_app && flutter test test/scenes/chat_room/repositories/chat_room_repository_test.dart`
- `cd client/playground_app && flutter test test/scenes/chat_room/controller/chat_room_controller_test.dart`

Expected:
- 两组测试全部通过

### Task 3: 前端整合 playground 壳层与微信风格页面

**Files:**
- Create: `client/playground_app/lib/scenes/im_playground/im_playground.dart`
- Create: `client/playground_app/lib/scenes/im_playground/controller/im_playground_controller.dart`
- Create: `client/playground_app/lib/scenes/im_playground/controller/im_playground_view_state.dart`
- Create: `client/playground_app/lib/scenes/im_playground/page/im_playground_page.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_login_view.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_shell_page.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_bottom_nav_bar.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_chat_room_page.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_chat_message_bubble.dart`
- Create: `client/playground_app/lib/scenes/im_playground/widgets/im_profile_page.dart`
- Create: `client/playground_app/test/scenes/im_playground/page/im_playground_page_test.dart`
- Modify: `client/playground_app/lib/registry/playground_registry.dart`
- Modify: `client/playground_app/test/widget_test.dart`

- [ ] **Step 1: 先写整合页面失败测试**

为 `ImPlaygroundPage` 写 widget 测试，覆盖：

- 无 session 时展示登录页
- 登录成功后进入底部双 tab 壳层
- 默认展示“聊天室”
- 可切换到“我的”
- 点击退出登录后返回登录页

- [ ] **Step 2: 运行整合页面测试，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/im_playground/page/im_playground_page_test.dart`

Expected:
- 测试失败，提示新页面或控制器尚未存在

- [ ] **Step 3: 实现整合态控制器**

在 `im_playground/controller` 下实现统一状态：

- 启动时检查本地 token
- 无 token 时进入登录态
- 登录成功后拉取资料并进入主壳层
- 提供退出登录能力
- 管理当前 tab 索引

要求：

- 复用现有 `AuthRepository`
- 不直接复用旧 `AuthPage` 的暗色界面
- 页面状态与聊天室控制器解耦，避免一个控制器同时处理页面切 tab 和 WebSocket 细节

- [ ] **Step 4: 实现微信风格登录页与主壳层**

在 `im_playground/widgets` 中实现：

- 浅色登录页
- 双 tab 底部导航
- 聊天室页面容器
- 我的页容器

视觉要求：

- 主色偏微信绿
- 页面背景浅灰白
- 导航、卡片、列表尽量克制
- 不保留当前 `AuthPage` 的黑色科技感背景

- [ ] **Step 5: 接入聊天室页面与我的页**

聊天室页面应展示：

- 顶部标题
- 连接状态提示
- 消息流
- 输入框与发送按钮

我的页应展示：

- 头像
- 昵称
- 手机号
- 用户 ID
- JWT 已登录提示
- 退出登录按钮

- [ ] **Step 6: 将新 playground 接入首页目录**

在 `playground_registry.dart` 中新增一项，例如：

- 标题：`聊天室整合演示`
- 描述：`演练 JWT 登录、WebSocket 鉴权、心跳保活与公共聊天室。`

保留旧 `用户认证`、`心跳通信`、`会话列表页` 等独立场景，避免破坏原有演示入口。

- [ ] **Step 7: 运行整合页面测试与主页回归**

Run:
- `cd client/playground_app && flutter test test/scenes/im_playground/page/im_playground_page_test.dart`
- `cd client/playground_app && flutter test test/widget_test.dart`

Expected:
- 新入口出现在 playground 首页
- 旧入口仍可正常渲染

### Task 4: 文档、汇报与全量验证

**Files:**
- Create: `docs/develop/report/2026-03-24-chat-room-ws-integration-report.md`
- Modify: `tasks/todo.md`

- [ ] **Step 1: 编写开发汇报文档**

在 `docs/develop/report/2026-03-24-chat-room-ws-integration-report.md` 中记录：

- 目标与范围
- 后端协议与状态设计
- 前端页面结构与关键交互
- 测试结果
- 已知限制与后续建议

- [ ] **Step 2: 更新任务清单**

在 `tasks/todo.md` 中补充本任务的完成状态与验证记录。

- [ ] **Step 3: 运行前端格式化与静态检查**

Run:
- `cd client/playground_app && dart format lib test`
- `cd client/playground_app && flutter analyze`
- `cd client/playground_app && flutter test`

Expected:
- 格式化无差异或已修正
- 新旧 playground 测试全部通过

- [ ] **Step 4: 运行后端最终回归**

Run:
- `cd server && cargo fmt --all --check`
- `cd server && cargo test`
- `cd server && cargo clippy --all-targets --all-features -- -D warnings`

Expected:
- 聊天室整合不影响既有 `/ws`、认证、更新接口行为

- [ ] **Step 5: 手动联调关键路径**

Run:
- `cd server && cargo run`
- `cd client/playground_app && flutter run`

手动检查：

- 短信登录后进入聊天室整合页
- 首次连接先显示连接中/认证中，再变为已连接
- 发送消息后能在聊天室消息流中看到结果
- 切换到“我的”可看到资料与退出登录按钮
- 退出登录后回到登录页，连接被关闭

