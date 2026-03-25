# server 项目架构评审与演进建议

## 1. 背景与结论

本次评审对象是 `server/` 目录下的 Rust + axum 后端服务。当前服务已经从最初的版本接口演进为一个包含认证、更新、WebSocket 和聊天室能力的模块化单体。

结论：

- 当前架构对 Playground/原型阶段是合理的，能够继续承载少量功能扩展。
- 当前架构还不适合直接承接“正式业务后端”的持续演进，尤其是在持久化、权限扩展、多实例部署、可观测性和接口稳定性方面准备不足。
- 最合适的演进方向不是立即拆微服务，而是先收敛为“模块化单体 + 明确分层 + 可替换适配器”的结构。

## 2. 当前架构概览

当前 `server/src/` 主要模块如下：

- `main.rs`
  - 启动 `TcpListener`
  - 打印访问地址
  - 启动 axum 服务
- `app.rs`
  - 定义 `AppState`
  - 装配全局路由
  - 承载 `/v`、`/conversation`、`/app/update` 等 HTTP 处理逻辑
- `auth/`
  - `handlers.rs`：短信验证码、登录、用户资料接口
  - `state.rs`：内存状态、用户与验证码管理
  - `jwt.rs`：JWT 签发与校验
  - `models.rs`：请求/响应模型
- `chat_room/`
  - `handler.rs`：聊天室 WebSocket 协议处理
  - `state.rs`：在线连接与广播状态
  - `protocol.rs`：消息协议模型
- `update/`
  - `service.rs`：更新信息拼装与版本比较
  - `models.rs`：更新接口模型
- `ws.rs`
  - Playground WebSocket echo 示例

测试主要集中在 `server/tests/`，覆盖了：

- 版本接口
- 更新接口
- JWT 与认证状态
- 认证 API
- WebSocket 接口
- 聊天室 WebSocket 集成行为

## 3. 当前架构合理的地方

### 3.1 已经具备模块化单体的基本雏形

当前代码没有把全部逻辑塞进 `main.rs` 或一个超大 `app.rs`，而是按能力分到 `auth`、`chat_room`、`update` 等目录。对于现阶段规模，这种划分足够清晰，也便于继续迭代。

### 3.2 路由装配集中，状态注入路径明确

`app.rs` 统一装配路由与 `AppState`，测试中也可以通过 `app_with_state` 注入状态。对原型阶段来说，这种写法简单直接，调试成本低。

### 3.3 测试覆盖优于一般 demo 项目

当前已有完整的接口级测试和部分状态/JWT 测试，说明这个项目不是“只能手点”的状态。对于后续重构，这一点很重要，因为已有测试可以承担回归保护作用。

### 3.4 文件规模仍处于可控范围

当前源文件都不算大，最大的是 `chat_room/handler.rs`，仍处在可读范围内。这意味着现在做架构整理的成本还低，属于“最好改的时候”。

## 4. 主要架构问题

### 4.1 `app.rs` 同时承担装配层和业务层职责

`app.rs` 目前不仅负责全局 `Router` 和 `AppState`，还直接承载以下逻辑：

- 版本接口返回
- 会话 mock 数据生成
- 更新接口调用

这会导致一个典型问题：随着 feature 增多，`app.rs` 会逐渐变成“全局交通枢纽 + 杂项控制器”，最终既难读，也难测。

更合理的方向是：

- `app.rs` 只负责依赖装配和路由 `merge`
- 每个 feature 自己导出 `router()`
- `conversation` 这种能力独立成模块，而不是继续挂在 `app.rs`

### 4.2 `state` 实际承担了 repository + service + config 的混合职责

`auth/state.rs` 当前不仅是状态容器，还负责：

- 验证码存储
- 验证码有效期判断
- 用户创建
- 用户查询
- `JWT_SECRET` 配置读取

这在 Playground 阶段很高效，但会带来两个后续问题：

- 一旦接数据库或缓存，`AuthState` 会被迫继续膨胀
- 测试虽然能跑，但领域规则和存储策略耦在一起，不利于替换实现

同类问题也出现在 `chat_room/state.rs`。它当前既管理连接生命周期，也负责消息编号生成和广播策略。

### 4.3 HTTP 鉴权与 WS 鉴权没有统一收口

当前存在两套鉴权路径：

- HTTP：`auth/handlers.rs` 里手动解析 `authorization`
- WS：`chat_room/handler.rs` 里手动解 JWT 再查用户

这会导致后续一旦出现下面这些需求时，修改点分散：

- Token 结构调整
- 支持更多 claims
- 增加黑名单/登出失效
- 增加角色/权限
- 更换 Bearer 提取规则

更合理的做法是抽出统一的鉴权组件，例如：

- `auth/service.rs`
- `shared/auth.rs`
- 自定义 axum extractor

让“解析 token -> 校验 -> 取当前用户”成为统一能力。

### 4.4 聊天室模型只适合单进程内存广播

`chat_room` 当前假设非常明确：

- 单公共聊天室
- 不持久化历史
- 单实例运行
- 内存里维护连接
- 通过 `mpsc::UnboundedSender` 广播

这对 demo 是对的，但对正式扩展会出现明显问题：

- `unbounded_channel` 缺少背压，慢连接理论上会造成无限堆积
- 消息 ID 仅在内存递增，多实例下无法保持一致
- 广播范围固定为单进程，横向扩容后实例之间彼此看不到消息
- 没有房间抽象，后续做多聊天室、私聊、群聊会迫使重写状态模型

结论不是“现在就上 Redis + MQ”，而是应该尽快把“协议处理”和“房间/连接管理”分层。

### 4.5 更新接口的输入模型已经先于策略复杂化

`/app/update` 接收：

- `platform`
- `brand`
- `currentVersion`
- `buildNumber`

但当前实现里真正参与策略决策的核心只有版本比较，其他字段大多尚未参与正式分支决策。这说明 API 契约已经开始比实际策略更复杂。

风险在于：

- 后面临时补条件会继续堆在一个函数里
- 平台差异、渠道差异、品牌差异会越来越难测
- 更新策略和静态配置耦合在代码常量中，不利于运营侧调整

### 4.6 缺少统一错误模型、配置模型和日志模型

目前项目能跑，但基础设施层仍偏 demo 级：

- 端口直接写死
- 错误多数直接映射到裸 `StatusCode`
- 日志使用 `println!`
- 没有区分启动配置、业务配置和测试配置

这会影响后续：

- 线上排障
- 客户端联调
- 错误码治理
- 多环境运行

## 5. 是否满足后续扩展需要

### 5.1 如果后续扩展仅限于 Playground 继续补能力

如果目标只是继续增加几个演示型接口，例如：

- 增加新的 mock API
- 增加新的演示型 WebSocket 端点
- 补几个简单认证能力

那么当前架构仍然可用，不必急着重构。

### 5.2 如果后续扩展是正式业务化

如果预期后续要做以下任一事项：

- 接数据库
- 增加多业务模块
- 做角色/权限
- 引入刷新 token 或登出
- 做多聊天室/群聊/历史消息
- 支持多实例部署
- 需要更清晰的错误响应与日志体系

那么当前架构不够稳，需要尽快演进。

准确地说，当前架构“支持继续做”，但“不适合无约束地继续长”。

## 6. 推荐的目标架构

建议演进为“模块化单体 + feature 分层 + adapter 可替换”的结构。

建议目录方向如下：

```text
server/src/
  main.rs
  app.rs
  config.rs
  error.rs
  shared/
    auth.rs
    response.rs
  conversation/
    mod.rs
    router.rs
    handlers.rs
    service.rs
    models.rs
  auth/
    mod.rs
    router.rs
    handlers.rs
    service.rs
    repository.rs
    models.rs
    jwt.rs
  chat_room/
    mod.rs
    router.rs
    handlers.rs
    service.rs
    hub.rs
    protocol.rs
    models.rs
  update/
    mod.rs
    router.rs
    handlers.rs
    service.rs
    repository.rs
    models.rs
```

设计原则：

- `router.rs` 只负责路由挂载
- `handlers.rs` 只做协议层解析与响应转换
- `service.rs` 承载业务规则
- `repository.rs` 定义存储接口，先保留内存实现
- `config.rs` 统一读取环境变量和默认值
- `error.rs` 统一错误类型与 HTTP 映射

## 7. 三阶段演进方案

### 阶段一：先做结构收敛，不改外部行为

目标：在不改变接口行为的前提下，先把模块边界整理出来。

建议动作：

- 从 `app.rs` 拆出 `conversation` 模块
- 让 `auth`、`chat_room`、`update` 都各自导出 `router()`
- 引入 `config.rs`，统一端口和 `JWT_SECRET`
- 引入统一 `AppError` / `ApiError`
- 把 `println!` 收敛到统一日志入口

阶段一完成标准：

- 现有 API 路径不变
- 现有测试全部通过
- `app.rs` 只保留装配职责

### 阶段二：补齐应用层与存储抽象

目标：把“业务规则”和“存储实现”拆开，为后续数据库接入做准备。

建议动作：

- `auth` 增加 `service.rs`
- 抽象用户仓储、验证码仓储接口
- 当前仍保留内存实现，作为 `in_memory` adapter
- `update` 抽出版本策略服务和更新配置源
- HTTP/WS 共用一套用户身份解析服务

阶段二完成标准：

- handler 不直接操作底层存储容器
- 状态对象只做依赖聚合，不承载完整业务逻辑
- 新增 service 层单元测试

### 阶段三：按真实业务需求逐步基础设施化

目标：只在需求真正出现时，再引入数据库、缓存和更复杂的消息传播机制。

建议动作：

- 认证数据迁移到数据库或持久化存储
- 验证码迁移到 Redis 一类的短期存储
- 聊天室按需要改造为房间模型
- 若需要横向扩容，再引入跨实例广播机制
- 补充结构化日志、trace id、健康检查、配置分层

阶段三完成标准：

- 新增基础设施不会倒逼大面积改 handler
- 多实例或持久化需求能够在 adapter 层落地
- 业务逻辑仍保留在 service 层

## 8. 近期最值得做的维护性改进

如果只选最有价值的几项，优先级建议如下：

1. 把 `app.rs` 收敛成纯装配层
2. 把 `conversation` 从 `app.rs` 拆成独立模块
3. 为 `auth` 和 `chat_room` 增加 service 层
4. 统一 HTTP 与 WS 的鉴权逻辑
5. 引入统一配置与错误类型

这五项完成后，项目的长期维护成本会明显下降，但不会引入过度设计。

## 9. 明确不建议现在做的事情

以下动作目前都偏早：

- 为当前规模拆微服务
- 为聊天室立即引入 MQ
- 为所有 feature 先做复杂 DDD 分层
- 在没有持久化需求前强行上数据库
- 在没有运营配置需求前引入复杂配置中心

当前更需要的是“边界清晰”和“替换容易”，不是“架构名词很多”。

## 10. 验证依据

本次评审基于以下事实：

- 已阅读 `server/src/` 当前模块结构与核心实现
- 已阅读 `server/tests/` 现有测试
- 已执行 `cd server && cargo test`
- 已执行 `cd server && cargo clippy --all-targets --all-features -- -D warnings`

当前结论不是基于猜测，而是基于现有代码状态得出。

## 11. 最终建议

建议把 `server` 定位为：

- 现在：模块化 Playground 后端
- 下一阶段：模块化单体应用
- 未来：按真实瓶颈决定是否拆基础设施或服务边界

如果后续继续在这个仓库上迭代，建议优先执行阶段一和阶段二，而不是继续把新能力直接堆进当前结构里。

## 12. 阶段一落地结果

截至 2026-03-25，阶段一“结构收敛”已经完成，当前状态如下：

- `conversation` 已从 `app.rs` 中拆出为独立 feature 模块
- `auth`、`update`、`chat_room`、`system` 均通过各自 `router()` 接入
- `app.rs` 已收敛为 `AppState` 与路由装配入口，不再直接承载具体业务 handler

阶段一完成后，项目的结构边界已经比原先清晰，但以下技术债仍然保留：

- `auth/state.rs` 仍混合了状态容器、业务规则与配置读取职责
- HTTP 与 WebSocket 鉴权仍未统一收口到共享组件
- `chat_room/state.rs` 仍是单进程内存广播模型
- 统一错误类型、统一配置对象和结构化日志尚未引入

因此，下一阶段应优先做“应用层与存储抽象”，而不是继续新增业务点把结构重新冲散。

## 13. 阶段二首批落地结果

截至 2026-03-25，阶段二的第一批改造已经完成，范围如下：

- 新增 `auth/service.rs`
  - 统一短信验证码生成
  - 统一验证码登录流程
  - 统一 `Authorization` 头解析
  - 统一 `token -> 当前用户` 解析
- 新增 `chat_room/service.rs`
  - 统一连接注册与移除
  - 统一发送 `AUTH_OK`、`AUTH_FAIL`、`PONG`
  - 统一广播聊天消息与空白消息忽略逻辑
- `auth/handlers.rs` 已退回协议层职责，不再直接处理 JWT 与底层状态细节
- `chat_room/handler.rs` 已改为通过 `AuthService` 和 `ChatRoomService` 完成鉴权与消息发送，不再直接耦合认证实现

这批改造的价值在于：

- HTTP 与 WebSocket 已共享同一套用户鉴权入口
- handler 层职责明显收窄
- 下一步继续抽 `repository` 或引入统一错误/配置对象时，改动面会更集中

但阶段二还没有完全结束，仍然保留以下后续点：

- `auth/state.rs` 仍兼具状态容器和内存仓储职责
- `chat_room/state.rs` 仍是单进程内存广播实现
- 统一错误类型与统一配置对象仍未落地
- `update` 还未进入 service/repository 抽象阶段

在上述基础上，配置层也已经完成一轮收口：

- 新增 `config.rs`，由 `AppConfig` 统一承载端口和 JWT 配置
- `main.rs` 已改为通过 `AppConfig` 启动服务
- `AuthState` 已移除 `jwt_secret`，避免状态层继续承担配置职责

这意味着当前剩余的核心技术债，已经更聚焦在“仓储抽象”和“统一错误模型”上，而不是配置散落问题。

统一错误模型这项技术债也已经完成第一轮落地：

- 新增 `error.rs`
- 由 `AppError` 表达应用层错误语义
- 由 `ApiError` 负责 HTTP 层响应映射
- `auth/handlers.rs` 已不再本地维护 `AuthServiceError -> StatusCode` 的映射函数

目前 `ApiError` 仍保持最小实现，只映射状态码，没有扩展统一 JSON 错误体。这是刻意保持行为兼容的选择，适合当前阶段；如果后续要统一客户端错误协议，可以在此基础上再扩展错误码和消息体。
