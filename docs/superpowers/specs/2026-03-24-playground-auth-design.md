# Playground 认证接口设计

> 目标：为 `server/` 提供一组 playground 阶段可用的短信验证码登录接口，使用内存状态模拟验证码与用户信息，使用真实 `jsonwebtoken` 生成 JWT，并支持基于 `Authorization: Bearer <token>` 的用户资料接口。

## 背景

当前 `server/` 已提供版本、会话列表、应用更新和 WebSocket Playground 接口，但还没有最基础的用户认证链路。  
为了支持前端联调，需要一套足够真实、又不引入数据库的认证接口：

- `POST /auth/sms`
- `POST /auth/login`
- `GET /user/profile`

这组接口的目标不是提供完整生产级认证系统，而是让 Playground 在联调阶段具备以下能力：

- 模拟发送短信验证码
- 模拟验证码登录
- 首次登录自动注册
- 生成真实 JWT
- 基于 Bearer Token 访问受保护接口

## 设计目标

- 保持后端当前项目结构清晰，不把认证逻辑堆进 `app.rs`
- 使用真实 `jsonwebtoken`，避免“看起来有 token，实际上是假串”的联调偏差
- 使用内存态存储验证码和用户，不引入数据库和迁移
- 保证接口行为明确，缺少或无效 token 时稳定返回 `401`
- 补齐回归测试，确保 Playground 行为可验证

## 非目标

本次不处理以下内容：

- 刷新令牌
- 多设备登录策略
- 风控和限流
- 短信服务商对接
- 密码登录
- 持久化存储

## 总体方案

采用“轻量集中式 `auth` 模块”方案：

- `app.rs` 只负责应用状态初始化和路由挂载
- 新增 `auth` 模块，集中处理：
  - 请求/响应模型
  - 内存状态
  - 验证码生成与校验
  - 用户自动注册
  - JWT 生成与校验
  - `Bearer Token` 解析

这样既能控制 `app.rs` 的体积，也不会在 playground 阶段引入过重的分层。

## 路由设计

### `POST /auth/sms`

请求体：

```json
{
  "phone": "13800138000"
}
```

行为：

- 校验手机号非空
- 生成 6 位随机数字验证码
- 把验证码写入内存 `sms_codes`
- 直接把验证码返回给客户端，方便 Playground 联调

响应示例：

```json
{
  "code": "123456"
}
```

### `POST /auth/login`

请求体：

```json
{
  "phone": "13800138000",
  "code": "123456"
}
```

行为：

- 校验手机号和验证码非空
- 从内存读取手机号对应验证码
- 验证码正确则继续
- 若手机号未注册，则自动创建用户
- 生成 JWT
- 返回 `token` 和 `user_id`

响应示例：

```json
{
  "token": "<jwt>",
  "user_id": "user-1"
}
```

错误场景：

- 验证码不存在或不匹配：`401`

### `GET /user/profile`

请求头：

```http
Authorization: Bearer <token>
```

行为：

- 解析 Bearer Token
- 校验 JWT 签名与过期时间
- 从 claims 中提取 `user_id`
- 从内存用户表返回模拟资料

响应示例：

```json
{
  "user_id": "user-1",
  "nickname": "13800138000",
  "avatar": "https://static.flashim.example.com/avatar/default.png",
  "phone": "13800138000"
}
```

错误场景：

- 缺少 `Authorization`：`401`
- 不是 Bearer 格式：`401`
- token 无效或过期：`401`

## 内存状态设计

认证状态挂在 `axum::extract::State` 中，通过 `Arc<RwLock<...>>` 共享。

建议结构：

- `sms_codes: HashMap<String, SmsCodeRecord>`
- `users_by_phone: HashMap<String, MockUser>`
- `users_by_id: HashMap<String, MockUser>`
- `next_user_id: u64`

其中：

- `SmsCodeRecord`
  - `code`
  - `expires_at`
- `MockUser`
  - `user_id`
  - `nickname`
  - `avatar`
  - `phone`

### 为什么保留验证码过期时间

虽然这是 Playground，但仍建议验证码附带简单过期时间，例如 5 分钟，原因有两个：

- 联调行为更接近真实认证系统
- 状态边界更清晰，避免一个旧验证码一直有效

如果后续前端联调想要更简单行为，也可以只在实现里固定较长时间，不影响当前接口形态。

## JWT 设计

使用真实 `jsonwebtoken` 生成和校验 JWT。

Claims 至少包含：

- `sub`：用户 ID
- `phone`：手机号
- `exp`：过期时间戳

约定：

- 签名算法：`HS256`
- 默认有效期：24 小时
- 密钥来源：优先读取 `JWT_SECRET` 环境变量；未配置时使用固定开发默认值

这样做的原因是：

- 联调阶段不要求密钥管理复杂化
- 但保留后续通过环境变量替换密钥的入口

## 自动注册策略

本次需求采用“登录即注册”：

- `phone` 首次通过验证码验证时，自动创建用户
- 默认昵称直接等于手机号
- 默认头像使用固定模拟 URL

这是 Playground 最省事、最稳定的方案，能让前端不依赖额外注册流程。

## 错误处理策略

统一使用明确的 HTTP 状态码：

- `200`：成功
- `401`：验证码错误、缺失 token、无效 token
- `400`：请求字段缺失或格式不合法

返回体可以保持简洁，至少带一个易读的错误信息字段，便于联调时定位问题。

## 文件拆分建议

建议新增：

- `server/src/auth/mod.rs`
- `server/src/auth/handlers.rs`
- `server/src/auth/jwt.rs`
- `server/src/auth/models.rs`
- `server/src/auth/state.rs`
- `server/tests/auth_api.rs`

职责约定：

- `mod.rs`：统一导出认证路由和状态类型
- `handlers.rs`：三个接口处理器
- `jwt.rs`：JWT claims、签发、校验、Bearer 解析
- `models.rs`：请求和响应模型、用户模型
- `state.rs`：认证内存状态与辅助方法

## 测试策略

至少覆盖：

- `POST /auth/sms` 返回 6 位验证码
- 正确验证码可登录并拿到 JWT
- 首次登录自动注册用户
- 错误验证码返回 `401`
- 合法 Bearer Token 可访问 `/user/profile`
- 缺失 Token 返回 `401`
- 非法 Token 返回 `401`

测试继续沿用现有 `tower::ServiceExt` + `oneshot` 风格，避免引入额外测试框架。

## 风险与边界

当前实现的主要边界是：

- 进程重启后内存状态丢失
- 不支持分布式实例共享登录态
- 没有真正的短信发送
- 没有刷新 token

这些都符合 Playground 阶段预期，不构成当前阻塞。
