# 认证系统升级设计

> 日期：2026-03-25
> 状态：待实施
> 范围：`server/` 认证后端、`client/playground_app/` 登录与设密引导

## 1. 背景与目标

当前认证系统仍依赖 `server/src/auth/state.rs` 的内存状态：

- 短信验证码保存在进程内，服务重启后丢失
- 用户资料保存在进程内，无法支撑真实环境
- 登录方式只有“手机号 + 验证码”
- 登录成功只返回 `token` 与 `user_id`，无法引导客户端完成首次设密

本次升级目标：

1. 将认证数据迁移到真实 PostgreSQL 数据库
2. 在保留短信验证码登录的基础上，新增密码设置、密码修改、密码登录
3. 登录成功时返回 `must_set_password`，供客户端强制引导设密
4. 数据模型预留未来接入微信登录、苹果登录的扩展空间
5. 保持当前 JWT 会话模型不大改，避免本次任务膨胀为整套令牌体系重构

## 2. 已确认约束

- 登录方式同时支持：
  - 手机号 + 验证码
  - 手机号 + 密码
- 未来第三方登录账号可以先独立注册，之后再可选绑定手机号
- 当登录成功但尚未设置本地密码时：
  - 后端仍下发正式登录 token
  - 响应中返回 `must_set_password = true`
  - 由客户端强制拦截正式业务流并引导设密
- 数据库直接使用 PostgreSQL，本地开发连接信息已经可用

## 3. 方案对比

### 方案 A：`users + auth_identities + password_credentials + sms_codes`

这是推荐方案。

- `users` 只表示账号主体
- `auth_identities` 表示各种登录身份，如手机号、微信、苹果
- `password_credentials` 表示本地密码凭据
- `sms_codes` 表示验证码记录

优点：

- 账号主体与登录身份解耦，适合“第三方先注册，再补绑手机号”
- 后续接微信、苹果时不需要推翻主模型
- 密码能力与第三方身份能力边界清晰

缺点：

- 比当前实现多出一层 identity 抽象
- 初期改造略多

### 方案 B：把手机号、密码、微信、苹果字段全部堆到 `users`

优点：

- 初期开发快

缺点：

- 用户主体和登录身份耦合
- 后续支持多身份绑定、换绑、账号合并会迅速变脏

不采用。

### 方案 C：`users + phone_accounts + social_accounts`

优点：

- 比直接堆字段更清晰

缺点：

- 登录方式越多，账户表种类越多
- 未来加邮箱等身份时仍要继续裂变新表

不采用。

## 4. 推荐架构

本次采用单体服务内的“认证领域模块 + PostgreSQL 持久化”方案，不拆微服务。

### 4.1 服务边界

- `server/src/auth/`
  - 继续作为认证领域入口
  - 新增数据库仓储层与密码服务
- `server/src/app.rs`
  - 负责装配数据库连接池与认证服务
- `client/playground_app/lib/scenes/auth/`
  - 扩展登录结果模型、资料模型、仓储、控制器、页面状态
- `client/playground_app/lib/scenes/im_playground/`
  - 同步接入“未设密码强制引导”

### 4.2 关键决策

#### ADR-001：用户主体与登录身份拆表

- 决策：`users` 与 `auth_identities` 分离
- 原因：支持多登录方式并存、未来第三方登录扩展、账号绑定/解绑与归并
- 影响：服务层需要先解析 identity，再获取 user

#### ADR-002：密码凭据独立存储

- 决策：密码不放在 `users` 或 `auth_identities`，单独放在 `password_credentials`
- 原因：密码属于本地认证能力，不属于所有身份类型共有字段
- 影响：`must_set_password` 的判断明确为“该用户是否存在密码凭据”

#### ADR-003：本次继续使用 JWT 正式会话

- 决策：未设密码用户仍返回正式 JWT
- 原因：这是当前已经确认的产品约束，避免本次引入临时 token / 双 token 新复杂度
- 风险：服务端无法强制阻断全部业务访问
- 缓解：客户端必须在登录后与冷启动恢复时统一检查 `must_set_password` / `has_password`

## 5. 数据模型设计

### 5.1 `users`

用途：账号主体，不关心登录方式。

建议字段：

- `id uuid primary key`
- `nickname text not null`
- `avatar_url text not null`
- `status text not null default 'active'`
- `created_at timestamptz not null`
- `updated_at timestamptz not null`

### 5.2 `auth_identities`

用途：描述某个账号可用的登录身份。

建议字段：

- `id uuid primary key`
- `user_id uuid not null references users(id)`
- `identity_type text not null`
- `identity_key text not null`
- `identity_key_normalized text not null`
- `is_verified boolean not null default false`
- `created_at timestamptz not null`
- `updated_at timestamptz not null`

约束：

- 唯一索引：`(identity_type, identity_key_normalized)`
- 普通索引：`user_id`

说明：

- `phone`：`identity_key_normalized` 存标准化手机号
- `wechat`：后续可存 `unionid` 或 `openid`
- `apple`：后续可存 Apple `sub`

### 5.3 `password_credentials`

用途：本地密码凭据，一位用户最多一条。

建议字段：

- `user_id uuid primary key references users(id)`
- `password_hash text not null`
- `password_updated_at timestamptz not null`
- `created_at timestamptz not null`
- `updated_at timestamptz not null`

说明：

- 只存哈希，不存明文
- 后续若引入密码历史或登录风控，可再拆历史表

### 5.4 `sms_codes`

用途：验证码发放与校验。

建议字段：

- `id uuid primary key`
- `phone text not null`
- `code text not null`
- `expires_at timestamptz not null`
- `consumed_at timestamptz`
- `created_at timestamptz not null`

索引建议：

- `phone`
- `expires_at`

说明：

- 只校验当前手机号最近一条未消费且未过期验证码
- 成功登录后标记 `consumed_at`

## 6. 接口设计

### 6.1 `POST /auth/sms`

请求：

```json
{
  "phone": "13800138000"
}
```

响应：

```json
{
  "code": "123456"
}
```

说明：

- 当前 playground 阶段仍保留返回验证码，便于联调
- 真实发短信可在后续接入供应商时替换

### 6.2 `POST /auth/login`

用途：验证码登录入口。

过渡期请求：

```json
{
  "login_type": "sms_code",
  "phone": "13800138000",
  "code": "123456"
}
```

兼容规则：

- 若未传 `login_type`，默认视为 `sms_code`

响应：

```json
{
  "token": "jwt-token",
  "user_id": "uuid-or-stable-id",
  "must_set_password": true
}
```

行为：

- 若手机号身份不存在，则创建 `users` 与 `auth_identities(phone)`
- 若该用户不存在密码凭据，则返回 `must_set_password = true`

### 6.3 `POST /auth/password/login`

请求：

```json
{
  "phone": "13800138000",
  "password": "Password123"
}
```

响应：

```json
{
  "token": "jwt-token",
  "user_id": "uuid-or-stable-id",
  "must_set_password": false
}
```

说明：

- 通过手机号 identity 找用户
- 再校验密码哈希

### 6.4 `POST /auth/password/set`

用途：首次设置密码。

请求：

```json
{
  "password": "Password123"
}
```

说明：

- 需要 Bearer Token
- 仅当当前用户还没有密码凭据时允许创建

### 6.5 `POST /auth/password/change`

请求：

```json
{
  "current_password": "Password123",
  "new_password": "Password456"
}
```

说明：

- 需要 Bearer Token
- 仅对已有密码用户生效

### 6.6 `GET /user/profile`

响应新增字段：

```json
{
  "user_id": "uuid-or-stable-id",
  "nickname": "13800138000",
  "avatar": "https://...",
  "phone": "13800138000",
  "has_password": false
}
```

说明：

- 用于冷启动恢复时继续判断是否需要强制进入设密页

## 7. 客户端流转设计

### 7.1 登录成功后的行为

- 短信登录成功
  - 保存 token
  - 若 `must_set_password = true`，进入设密页
  - 否则继续进入资料页或 IM 主界面

- 密码登录成功
  - 直接进入正式业务流

### 7.2 冷启动恢复

- 若本地存在 token：
  - 调 `GET /user/profile`
  - 若 `has_password = false`，直接进入设密页
  - 否则进入正式业务流

### 7.3 设密页要求

- 至少包含：
  - 新密码输入
  - 确认密码输入
  - 提交按钮
  - 错误提示
- 设密成功后：
  - 重新拉一次 profile，或直接本地收敛为 `hasPassword=true`
  - 再放行业务流

## 8. 密码规则与安全边界

本次先采用最小可用规则：

- 长度 8 到 32
- 必须同时包含字母和数字
- 服务端做强校验
- 客户端做前置提示

安全要求：

- 密码仅存哈希
- 登录与改密错误统一返回，不泄露是否存在具体账号细节
- 验证码登录成功后要消费验证码，避免重复使用

## 9. 错误码约定

- `400 Bad Request`
  - 缺字段
  - 手机号格式错误
  - 密码格式错误
- `401 Unauthorized`
  - 验证码错误
  - 密码错误
  - token 无效
- `409 Conflict`
  - 已有密码却调用首次设密
  - 无密码却调用改密
  - 未来绑定手机号冲突
- `500 Internal Server Error`
  - 数据库异常
  - 哈希计算异常

## 10. 数据库与配置

本地调试数据库：

- host: `localhost`
- port: `5432`
- database: `app_db`
- user: `app`
- password: `app123456`

建议新增服务端配置项：

- `DATABASE_URL`

建议默认值：

```text
postgres://app:app123456@localhost:5432/app_db
```

说明：

- 该默认值只用于本地开发
- 生产环境必须通过环境变量覆盖

## 11. 测试范围

### 11.1 后端

- 验证码登录创建新用户并返回 `must_set_password=true`
- 已设密码用户验证码登录返回 `must_set_password=false`
- 密码登录成功
- 错误密码登录失败
- 无密码用户密码登录失败
- 首次设密成功
- 重复首次设密返回冲突
- 改密成功
- 当前密码错误时改密失败
- `GET /user/profile` 返回 `has_password`

### 11.2 客户端

- 登录响应包含 `mustSetPassword=true` 时进入设密态
- 设密成功后进入正式业务态
- 冷启动恢复时若 `hasPassword=false`，仍进入设密态
- 密码登录与设密表单校验

## 12. 风险与缓解

### 风险 1：客户端强拦截但服务端未强限制

- 原因：本次明确不做临时 token
- 缓解：客户端所有主入口都统一检查 `must_set_password` / `has_password`

### 风险 2：数据库迁移引入较大改动面

- 原因：当前认证完全依赖内存状态
- 缓解：保留 chat room 和其他业务对 `AuthService` 的调用入口不变，先在服务内部替换实现

### 风险 3：未来第三方登录字段语义提前锁死

- 缓解：身份统一走 `auth_identities`，只在 `identity_type` 与标准化策略上做有限约定

## 13. 本次不做

- 微信登录、苹果登录真实接入
- 刷新 token / refresh token 体系
- 设备管理、踢下线、登录审计
- 短信供应商接入
- 服务端强制“未设密码禁止访问业务接口”
