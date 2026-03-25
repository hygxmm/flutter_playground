# Playground 登录测试补强计划

> 日期：2026-03-24
> 目标：为当前登录相关功能补齐更全面的测试，重点校验登录链路、异常分支、状态切换与边界行为；同时把“接口请求测试”和“数据模型测试”拆开维护。

## 现状判断

当前仓库已经有一批登录相关测试：

- 后端已有 `server/tests/auth_api.rs`，覆盖了短信发送、登录成功、错误验证码、资料查询的主路径。
- 前端已有 `client/playground_app/test/scenes/auth/` 下的 `network`、`repositories`、`controller`、`page` 测试。

但目前仍有几个明显缺口：

- 前端缺少独立的数据模型测试，`AuthLoginResult`、`AuthUserProfile` 的 JSON 解析边界没有单独覆盖。
- 前端网络层缺少异常响应和鉴权头边界测试，例如空 token、错误响应结构、缺少 `code` 字段。
- 前端仓储层与控制器层缺少失败路径和恢复逻辑测试，例如资料拉取失败后清 token、初始化会话失效后的回退、重复发送验证码的保护。
- 后端路由测试缺少 `400` 输入校验、Bearer 格式错误、同手机号重复登录用户复用等边界。
- 后端纯逻辑缺少独立单测，尤其是 JWT 解析与 `AuthState` 的验证码/用户状态行为。

## 推荐方案

推荐采用“按层拆分、最小改动”的方案，只补测试，不调整现有业务实现结构。

### 方案 A：只在现有测试文件里继续追加用例

优点：

- 改动少，速度快。

缺点：

- 接口请求测试和数据模型测试会继续混在一起。
- 后续定位失败会更慢，不符合这次“单独写”的要求。

### 方案 B：按职责拆分测试文件并补齐边界

优点：

- 能严格分开接口请求测试、数据模型测试、状态逻辑测试。
- 与现有 `conversation` / `app_update` 测试组织方式更一致。
- 后续回归时更容易按层定位问题。

缺点：

- 会新增少量测试文件，初次整理成本略高。

### 方案 C：顺手重构登录模块再补测试

优点：

- 理论上可以进一步提升可测性。

缺点：

- 这次目标是补测试，不是改实现。
- 风险和改动面都明显超出当前需求。

结论：采用方案 B。

## 拟定覆盖范围

### 后端 `server/`

保留接口级测试在现有 `server/tests/auth_api.rs`，继续补齐：

- `/auth/sms`
  - 手机号为空返回 `400`
- `/auth/login`
  - 手机号为空返回 `400`
  - 验证码为空返回 `400`
  - 同一手机号重复登录时复用同一 `user_id`
- `/user/profile`
  - `Authorization` 不是 `Bearer <token>` 格式时返回 `401`
  - token 合法但用户不存在时返回 `401`

新增纯逻辑测试文件，避免把请求测试和状态/JWT 逻辑混在一起：

- `server/tests/auth_jwt.rs`
  - `generate_token` 生成的 token 可被 `decode_token` 正确解析
  - 非法 token 解码失败
  - 过期 token 解码失败
  - `extract_bearer_token` 仅接受标准 `Bearer ` 前缀
- `server/tests/auth_state.rs`
  - 验证码保存后可校验成功
  - 不存在或错误验证码校验失败
  - 过期验证码校验失败
  - 同手机号重复获取用户时复用同一用户
  - 不同手机号会生成不同用户

说明：

- `server/src/auth/models.rs` 里的结构体本身几乎没有自定义逻辑，后端这里我会把“数据模型边界”主要落在接口断言和状态/JWT 逻辑测试里，而不是为了拆分而写价值很低的纯字段测试。

### 前端 `client/playground_app/`

接口请求测试继续留在 `test/scenes/auth/network/`，补齐：

- `auth_api_test.dart`
  - `requestSmsCode` 响应根节点不是 Map 时抛 `FormatException`
  - `requestSmsCode` 缺少/空 `code` 时抛 `FormatException`
  - `login` 响应根节点不是 Map 时抛 `FormatException`
  - `fetchProfile` 在 token 为空白时不注入 `Authorization`
  - `fetchProfile` 响应根节点不是 Map 时抛 `FormatException`

新增数据模型测试，独立放在 `test/scenes/auth/entities/`：

- `auth_login_result_test.dart`
  - 正常 JSON 解析
  - 缺少字段时按当前实现回退为空字符串
- `auth_user_profile_test.dart`
  - 正常 JSON 解析
  - 缺少字段时按当前实现回退为空字符串

继续补齐仓储与控制器测试：

- `auth_repository_test.dart`
  - `hasSession` 对空白 token 返回 `false`
  - 登录后资料拉取失败时清除 token 并继续抛错
  - `fetchProfile`/`sendSmsCode` 委托行为正确
- `auth_controller_test.dart`
  - 已有会话且资料拉取成功时进入资料态
  - 已有会话但资料拉取失败时清理会话并回到登录态
  - 非法手机号/非法验证码直接展示错误，不发请求
  - 发送验证码失败时展示错误
  - 倒计时中重复发送验证码会被忽略
  - 登录失败时恢复提交状态并展示错误
  - 登录时会先做 `trim`

页面层保留在 `auth_page_test.dart`，按必要性补充 1 到 2 个用户可见回归：

- 初始化已有会话时直接展示资料页
- 输入非法手机号点击发送验证码后展示错误提示

## 文件变更草案

- Modify: `server/tests/auth_api.rs`
- Create: `server/tests/auth_jwt.rs`
- Create: `server/tests/auth_state.rs`
- Create: `client/playground_app/test/scenes/auth/entities/auth_login_result_test.dart`
- Create: `client/playground_app/test/scenes/auth/entities/auth_user_profile_test.dart`
- Modify: `client/playground_app/test/scenes/auth/network/auth_api_test.dart`
- Modify: `client/playground_app/test/scenes/auth/repositories/auth_repository_test.dart`
- Modify: `client/playground_app/test/scenes/auth/controller/auth_controller_test.dart`
- Modify: `client/playground_app/test/scenes/auth/page/auth_page_test.dart`
- Modify: `tasks/todo.md`

## 验证方案

- `cd server && cargo test --test auth_api --test auth_jwt --test auth_state`
- `cd client/playground_app && flutter test test/scenes/auth`
- `cd server && cargo test`
- `cd client/playground_app && flutter test`

如时间允许，再补：

- `cd client/playground_app && flutter analyze`

## 待你确认的默认假设

- 默认范围同时包含后端登录接口和前端 playground 登录模块。
- “接口请求测试和数据模型测试单独写”这里我会严格拆开前端 `network` 与 `entities`；后端则拆成“接口测试”和“状态/JWT 逻辑测试”，不额外增加低价值的纯结构体字段测试。
- 本次以补齐测试为主，不主动改业务实现；只有在测试暴露真实缺陷时，才做最小必要修复。
