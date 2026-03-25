# server WebSocket playground 实施计划

## 背景

- 当前 `server/` 只有普通 HTTP 路由：`/v` 和 `/conversation`
- 本次目标是在 playground 阶段新增一个最小可用的 WebSocket 端点 `/ws`
- 范围只包含欢迎消息、文本回声和基础日志，不做认证、不做协议抽象、不做状态管理

## 可选方案

### 方案 A：把 `/ws` 处理器直接放在 `server/src/app.rs`

优点：

- 最小改动，和当前项目体量匹配
- 路由、处理器、欢迎消息和 echo 逻辑可以一次看清
- 对 playground 练习最直接

缺点：

- `app.rs` 会继续变大
- 后续如果再加连接管理或消息协议，后面大概率还要拆分

### 方案 B：新增 `server/src/ws.rs` 模块，`app.rs` 只保留路由注册

优点：

- 边界更清晰
- 后续从 playground 演进到正式实现时更好扩展
- 可以把连接日志、欢迎消息、消息循环独立组织

缺点：

- 比方案 A 多一个文件和一点导出成本
- 对当前极小范围需求来说，略多一层结构

## 推荐方案

推荐 **方案 B**。

原因：

- 这次功能很小，但 WebSocket 逻辑和普通 HTTP 处理器的模型不同，单独成模块更容易保持 `app.rs` 简洁
- 新模块仍然足够小，不会构成过度设计
- 后面如果继续练习心跳、广播、连接管理，可以直接在模块内扩展，不用再拆一次

## 设计说明

### 路由与行为

- 在 `server/src/app.rs` 为 `GET /ws` 注册 WebSocket Upgrade 路由
- 握手完成后：
  - 控制台打印“连接建立”日志
  - 立即向客户端发送一条欢迎文本消息
  - 进入接收循环
- 收到客户端文本消息后：
  - 服务端回复 `echo: {原始消息}`
- 连接结束时：
  - 控制台打印“连接断开”日志

### 非目标

- 不做用户认证
- 不做连接池或广播
- 不处理二进制消息
- 不做复杂错误恢复，只保证连接正常关闭

### 测试策略

- 先写失败测试，再写实现
- 保留已有 `version_api.rs` 不动，新增独立测试文件，例如 `server/tests/websocket_api.rs`
- 测试通过真实监听端口建立 WebSocket 连接，验证：
  - 连接后先收到欢迎消息
  - 发送文本后收到 `echo: ...`

### 依赖调整

- `axum` 需要开启 `ws` feature
- 测试侧增加 WebSocket 客户端依赖，用于真实连接 `/ws`

## 计划步骤

1. 更新 `tasks/todo.md`，登记本次 playground WebSocket 任务
2. 编写 `/ws` 的失败测试，先验证欢迎消息和 echo 行为
3. 运行单测，确认测试先失败
4. 在 `server/src/app.rs` 和新增的 `server/src/ws.rs` 中实现最小逻辑
5. 运行 `cargo fmt --all`
6. 运行 `cargo test`
7. 运行 `cargo clippy --all-targets --all-features -- -D warnings`

## 预计改动文件

- 修改：`server/Cargo.toml`
- 修改：`server/src/app.rs`
- 新增：`server/src/ws.rs`
- 修改：`server/src/lib.rs`
- 新增：`server/tests/websocket_api.rs`
- 修改：`tasks/todo.md`
