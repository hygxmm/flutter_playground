# 当前任务清单

## 2026-03-25 PostgreSQL 认证系统升级

- [x] 完成需求澄清与设计确认
- [x] 输出认证升级设计文档
- [x] 输出认证升级实施计划
- [x] 完成后端 PostgreSQL 认证改造
- [x] 完成客户端密码登录与设密引导改造
- [x] 完成联调与全量验证

### 当前进度

- [x] 已确认：同时支持验证码登录与密码登录
- [x] 已确认：未来第三方登录可先独立注册，再补绑手机号
- [x] 已确认：未设密码用户登录成功后仍返回正式 token，由客户端强制引导设密
- [x] 已确认：数据库直接使用 PostgreSQL，本地调试连接为 `postgres://app:app123456@localhost:5432/app_db`
- [x] 已完成：设计文档 `discuss/2026-03-25-auth-system-upgrade-design.md`
- [x] 已完成：实施计划 `discuss/2026-03-25-auth-system-upgrade-plan.md`
- [x] 已完成：后端数据库迁移、仓储层、密码哈希与认证接口实现
- [x] 已完成：Flutter 登录状态机、密码登录页、设密页与 IM 引导改造
- [x] 已完成：验证码登录返回 `must_set_password` 并由客户端强制进入设密流程
- [x] 已完成：`/auth/password/login`、`/auth/password/set`、`/auth/password/change` 对应前后端接入

### 验证记录

- [x] `cd server && cargo fmt --all`
- [x] `cd server && cargo test`
- [x] `cd server && cargo clippy --all-targets --all-features -- -D warnings`
- [x] `cd client/playground_app && dart format lib test`
- [x] `cd client/playground_app && flutter analyze`
- [x] `cd client/playground_app && flutter test`

## 2026-03-25 认证系统数据库选型调研

- [x] 完成当前认证系统状态阅读
- [x] 完成关系型数据库横向调研
- [x] 输出数据库选型调研报告

### 当前进度

- [x] 已完成：阅读 `server/src/auth/service.rs` 与 `server/src/auth/state.rs`
- [x] 已完成：确认当前认证数据仍为纯内存存储
- [x] 已完成：调研 `PostgreSQL`、`MySQL`、`MariaDB`、`SQLite`
- [x] 已完成：输出报告 `docs/research/project/2026-03-25-auth-database-selection.md`

### 验证记录

- [x] 纯文档调研任务，无代码与依赖变更

## 2026-03-25 server 架构评审与演进规划

- [x] 完成当前 `server` 架构阅读与测试验证
- [x] 完成架构合理性、扩展性与可维护性评审
- [x] 输出阶段化演进建议文档
- [x] 输出第一阶段结构收敛实施计划
- [x] 完成第一阶段结构收敛代码改造
- [x] 完成第一阶段结构收敛验证
- [x] 输出第二阶段应用层与鉴权收口实施计划
- [x] 完成第二阶段首批 `auth/chat_room service` 改造
- [x] 完成第二阶段首批验证
- [x] 完成配置层抽离与 `JWT_SECRET` 收口
- [x] 完成统一 `AppError / ApiError` 收口

### 当前进度

- [x] 已完成：阅读 `server/src` 与 `server/tests` 当前实现
- [x] 已完成：验证 `cd server && cargo test`
- [x] 已完成：验证 `cd server && cargo clippy --all-targets --all-features -- -D warnings`
- [x] 已完成：评审文档 `discuss/2026-03-25-server-architecture-review.md`
- [x] 已完成：实施计划 `discuss/2026-03-25-server-stage1-structure-refactor-plan.md`
- [x] 已完成：实施计划 `discuss/2026-03-25-server-stage2-service-refactor-plan.md`
- [x] 已完成：`conversation`、`auth`、`update`、`chat_room`、`system` 路由出口收敛
- [x] 已完成：`server/src/app.rs` 收敛为纯装配层
- [x] 已完成：`server/src/auth/service.rs`，统一短信、登录和 token 鉴权
- [x] 已完成：`server/src/chat_room/service.rs`，统一连接注册、AUTH_OK/PONG/广播发送
- [x] 已完成：HTTP 与 WS 共用 `AuthService` 的当前用户解析能力
- [x] 已完成：`server/src/config.rs`，将端口与 JWT 配置从状态层抽离
- [x] 已完成：`AuthState` 移除 `jwt_secret`，改由 `AppConfig -> AuthService` 注入
- [x] 已完成：`server/src/error.rs`，统一 `AppError / ApiError`
- [x] 已完成：HTTP 层错误映射从 `auth/handlers.rs` 中移除

### 验证记录

- [x] `cd server && cargo fmt --all`
- [x] `cd server && cargo test`
- [x] `cd server && cargo clippy --all-targets --all-features -- -D warnings`
- [x] `cd server && cargo test --test auth_service --test chat_room_service`
- [x] `cd server && cargo test --test config`
- [x] `cd server && cargo test --test error_api`

## 2026-03-24 聊天室 WebSocket 与 JWT 认证整合

- [x] 完成需求澄清与方案确认
- [x] 完成设计文档
- [x] 完成实施计划
- [x] 编写后端聊天室 WebSocket 失败测试
- [x] 实现 `/chat_room/ws` 鉴权、心跳与广播
- [x] 编写前端聊天室数据层与控制器失败测试
- [x] 实现整合 playground、聊天室和我的页
- [x] 输出开发汇报并完成全量验证

### 当前进度

- [x] 已确认：登录流采用“短信登录 -> JWT -> 进入聊天室”的完整体验
- [x] 已确认：聊天室范围为单公共聊天室，仅在线广播，不做历史持久化
- [x] 已确认：`我的` 页面为精简版，只展示资料、登录状态与退出登录
- [x] 已完成：设计文档 `docs/superpowers/specs/2026-03-24-chat-room-ws-integration-design.md`
- [x] 已完成：实施计划 `discuss/2026-03-24-chat-room-ws-integration-plan.md`
- [x] 已完成：后端 `chat_room` 模块、`AppState` 和 `/chat_room/ws`
- [x] 已完成：前端 `chat_room` 数据层与 `im_playground` 整合页
- [x] 已完成：playground 首页“聊天室整合演示”入口接入
- [x] 已完成：开发汇报 `docs/develop/report/2026-03-24-chat-room-ws-integration-report.md`

### 验证记录

- [x] `cd server && cargo test --test chat_room_ws`
- [x] `cd server && cargo fmt --all`
- [x] `cd server && cargo test`
- [x] `cd server && cargo clippy --all-targets --all-features -- -D warnings`
- [x] `cd client/playground_app && flutter test test/scenes/chat_room/repositories/chat_room_repository_test.dart test/scenes/chat_room/controller/chat_room_controller_test.dart`
- [x] `cd client/playground_app && flutter test test/scenes/im_playground/page/im_playground_page_test.dart`
- [x] `cd client/playground_app && dart format lib test`
- [x] `cd client/playground_app && flutter analyze`
- [x] `cd client/playground_app && flutter test`

## 2026-03-24 playground 登录测试补强

- [x] 完成登录测试范围梳理与方案确认
- [x] 拆分接口请求测试与数据模型测试
- [x] 补齐后端认证接口与 JWT/状态逻辑测试
- [x] 补齐前端认证模块实体、网络层、仓储层、控制器与页面测试
- [x] 完成登录相关分层验证与静态检查

### 当前进度

- [x] 已确认：前端 `network` 与 `entities` 测试分开维护
- [x] 已完成：后端新增 `auth_jwt.rs`、`auth_state.rs`
- [x] 已完成：前端新增 `entities/auth_login_result_test.dart`、`entities/auth_user_profile_test.dart`
- [x] 已完成：后端 `auth_api.rs` 边界用例补齐
- [x] 已完成：前端 `auth_api`、`auth_repository`、`auth_controller`、`auth_page` 边界用例补齐

### 验证记录

- [x] `cd server && cargo test --test auth_api --test auth_jwt --test auth_state`
- [x] `cd client/playground_app && flutter test test/scenes/auth`
- [x] `cd server && cargo fmt --all --check && cargo test`
- [x] `cd client/playground_app && dart format --output=none --set-exit-if-changed test`
- [x] `cd client/playground_app && flutter analyze`
- [x] `cd client/playground_app && flutter test`

## 2026-03-24 playground 心跳通信

- [x] 完成需求澄清与方案确认
- [x] 完成设计文档
- [x] 完成实施计划
- [x] 编写心跳通信数据层与控制器失败测试
- [x] 实现连接状态、日志、发送与自动重连
- [x] 接入 playground 首页入口并完成回归验证

### 当前进度

- [x] 已确认：页面展示 `连接中`、`已连接`、`已断开`
- [x] 已确认：支持连接、断开、发送、日志面板、自动重连
- [x] 已确认：自动重连仅对异常断开生效，手动断开不重连
- [x] 已确认：目录结构对齐现有 `conversation` 模块
- [x] 已完成：`heartbeat` 模块的实体、网络层、仓储、控制器、页面与组件
- [x] 已完成：playground 首页“心跳通信”入口接入
- [x] 已完成：失败测试、全量测试与静态检查

### 验证记录

- [x] `cd client/playground_app && flutter test test/scenes/heartbeat/repositories/heartbeat_repository_test.dart test/scenes/heartbeat/controller/heartbeat_controller_test.dart test/scenes/heartbeat/page/heartbeat_page_test.dart test/widget_test.dart`
- [x] `cd client/playground_app && flutter pub get`
- [x] `cd client/playground_app && dart format lib test`
- [x] `cd client/playground_app && flutter test`
- [x] `cd client/playground_app && flutter analyze`

## 2026-03-20 server WebSocket playground

- [x] 完成 `/ws` 方案确认
- [x] 完成实施计划文档
- [x] 编写 WebSocket 失败测试
- [x] 实现欢迎消息、echo 与连接日志
- [x] 完成格式化、测试与静态检查

### 当前进度

- [x] 已确认：这是 playground 阶段练习，不做认证
- [x] 已确认：客户端连接后先收到欢迎消息
- [x] 已确认：客户端发送文本后收到 `echo: {原始消息}`
- [x] 已完成：`/ws` 最小 WebSocket 路由与处理逻辑

### 验证记录

- [x] `cd server && cargo test --test websocket_api`
- [x] `cd server && cargo fmt --all --check`
- [x] `cd server && cargo test`
- [x] `cd server && cargo clippy --all-targets --all-features -- -D warnings`

## 2026-03-18 烟花秀功能

- [x] 完成视觉方向确认
- [x] 完成设计文档
- [x] 完成实现计划
- [x] 编写失败测试
- [x] 实现主页入口与烟花页
- [x] 完成格式化、测试与静态检查

### 当前进度

- [x] 第 1 批任务：应用壳层、主页入口、烟花页骨架、烟花引擎最小实现
- [x] 第 2 批任务：CustomPainter 烟花渲染与视觉层次打磨
- [x] 第 3 批任务：全量验证与手动运行检查

### 验证记录

- [x] `cd client && dart format lib test`
- [x] `cd client && flutter test`
- [x] `cd client && flutter analyze`
- [x] `cd client && flutter run -d chrome -t lib/main.dart`
- [ ] `cd client && flutter run -d macos -t lib/main.dart`
  - 受本机 `xcodebuild` 缺失影响，无法完成 macOS 启动验证

## 2026-03-20 playground conversation 数据层

- [x] 完成数据层方案确认
- [x] 完成实施计划文档
- [x] 添加 `dio` 与测试依赖
- [x] 编写 conversation 数据层失败测试
- [x] 实现实体类、请求层与仓储层
- [x] 完成格式化、测试与静态检查

### 当前进度

- [x] 已确认范围只包含数据层，不包含 UI
- [x] 已确认分层为配置、实体、请求层、仓储层
- [x] 已完成：基础地址配置、`ConversationApi`、`ConversationRepository` 与实体解析
- [x] 已完成：独立网络测试、实体测试、仓储测试

### 验证记录

- [x] `cd client/playground_app && flutter test test/scenes/conversation`
- [x] `cd client/playground_app && dart format lib test`
- [x] `cd client/playground_app && flutter test`
- [x] `cd client/playground_app && flutter analyze`

## 2026-03-20 playground 会话列表页

- [x] 完成页面方案确认
- [x] 完成设计文档
- [x] 完成实施计划
- [x] 编写控制器与页面失败测试
- [x] 实现骨架屏、成功态、空态与失败态
- [x] 接入 playground 目录并完成回归验证

### 当前进度

- [x] 已确认：仅实现列表页主体，顶部和底部先简化
- [x] 已确认：进入页面后自动请求
- [x] 已确认：首屏使用骨架屏
- [x] 已完成：控制器、状态模型、页面与组件分层
- [x] 已完成：playground 入口接入与主页回归测试

### 验证记录

- [x] `cd client/playground_app && flutter test test/scenes/conversation/controller/conversation_controller_test.dart test/scenes/conversation/page/conversation_page_test.dart test/widget_test.dart`
- [x] `cd client/playground_app && dart format lib test`
- [x] `cd client/playground_app && flutter test`
- [x] `cd client/playground_app && flutter analyze`

## 2026-03-18 烟花动画问题修复

- [x] 完成问题定位与修复方案确认
- [x] 编写动画回归失败测试
- [x] 修复升空节奏、到顶即炸与双重爆炸问题
- [x] 完成格式化与测试验证

### 当前进度

- [x] 已确认根因：升空末端仍在下落、爆炸前存在停顿、爆炸阶段叠画两层粒子
- [x] 已完成：引擎时序修复与绘制阶段互斥
- [x] 已完成：回归测试与全量验证

### 验证记录

- [x] `cd client && flutter test test/fireworks/fireworks_page_test.dart`
- [x] `cd client && dart format lib/fireworks test/fireworks`
- [x] `cd client && flutter test`
- [x] `cd client && flutter analyze`
