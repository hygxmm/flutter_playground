# `POST /auth/login` 验证文档

## 1. 接口用途

使用手机号和短信验证码完成登录。  
如果手机号首次出现，会自动注册用户；默认昵称直接等于手机号。

## 2. 前置条件

- 本地 Rust 后端已启动
- 当前实现固定监听 `http://127.0.0.1:3001`
- 需要先通过 `/auth/sms` 获取验证码

## 3. 成功场景测试 Curl

第一步，先拿验证码：

```bash
curl -s -X POST "http://127.0.0.1:3001/auth/sms" \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138001"}'
```

假设返回：

```json
{
  "code": "654321"
}
```

第二步，用这个验证码登录：

```bash
curl -i -X POST "http://127.0.0.1:3001/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138001","code":"654321"}'
```

## 4. 成功场景预期结果

状态码：

```text
HTTP/1.1 200 OK
```

响应体示例：

```json
{
  "token": "<JWT_TOKEN>",
  "user_id": "user-1"
}
```

说明：

- `token` 是真实 `jsonwebtoken` 生成的 JWT，不是占位字符串
- `user_id` 采用内存自增规则，格式为 `user-<n>`
- 如果当前进程里已经登录过其他手机号，`user_id` 不一定是 `user-1`

## 5. 失败场景测试 Curl

```bash
curl -i -X POST "http://127.0.0.1:3001/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138001","code":"000000"}'
```

## 6. 失败场景预期结果

状态码：

```text
HTTP/1.1 401 Unauthorized
```

当前实现没有自定义错误 JSON，返回体可以为空。

## 7. 本次结果汇报

本接口当前代码行为已经由自动化测试覆盖，验证点包括：

- 正确验证码时返回 `200`
- 响应体包含非空 `token`
- 响应体包含 `user_id`
- 错误验证码时返回 `401`

对应测试文件：

- [auth_api.rs](/Volumes/D/codex+gpt-5.4+superpowers/server/tests/auth_api.rs)

对应测试名：

- `post_auth_login_returns_token_and_user_id`
- `post_auth_login_with_wrong_code_returns_401`

验证结论：

> `POST /auth/login` 当前实现满足“登录即注册 + 返回真实 JWT”的 playground 需求，可直接用于客户端登录态联调。
