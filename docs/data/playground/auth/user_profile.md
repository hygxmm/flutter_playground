# `GET /user/profile` 验证文档

## 1. 接口用途

读取当前登录用户的模拟资料。  
该接口受 JWT 保护，必须在请求头中携带标准 Bearer Token。

## 2. 前置条件

- 本地 Rust 后端已启动
- 当前实现固定监听 `http://127.0.0.1:3001`
- 需要先通过 `/auth/login` 获取 `token`
- 请求头必须使用：

```text
Authorization: Bearer <token>
```

## 3. 成功场景测试 Curl

假设已经通过 `/auth/login` 拿到 token：

```text
<JWT_TOKEN>
```

调用资料接口：

```bash
curl -i "http://127.0.0.1:3001/user/profile" \
  -H "Authorization: Bearer <JWT_TOKEN>"
```

## 4. 成功场景预期结果

状态码：

```text
HTTP/1.1 200 OK
```

响应体示例：

```json
{
  "user_id": "user-1",
  "nickname": "13800138003",
  "avatar": "https://static.flashim.example.com/avatar/default.png",
  "phone": "13800138003"
}
```

说明：

- `user_id` 由 JWT 中的 `sub` 解析得到
- `nickname` 默认等于手机号
- `avatar` 当前是固定模拟地址
- `phone` 为登录手机号

## 5. 缺失 Token 测试 Curl

```bash
curl -i "http://127.0.0.1:3001/user/profile"
```

预期结果：

```text
HTTP/1.1 401 Unauthorized
```

## 6. 非法 Token 测试 Curl

```bash
curl -i "http://127.0.0.1:3001/user/profile" \
  -H "Authorization: Bearer invalid-token"
```

预期结果：

```text
HTTP/1.1 401 Unauthorized
```

当前实现没有自定义错误 JSON，返回体可以为空。

## 7. 本次结果汇报

本接口当前代码行为已经由自动化测试覆盖，验证点包括：

- 合法 Bearer Token 返回 `200`
- 可正确返回 `user_id`、`nickname`、`avatar`、`phone`
- 缺失 token 返回 `401`
- 非法 token 返回 `401`

对应测试文件：

- [auth_api.rs](/Volumes/D/codex+gpt-5.4+superpowers/server/tests/auth_api.rs)

对应测试名：

- `get_user_profile_with_valid_bearer_token_returns_profile`
- `get_user_profile_without_token_returns_401`
- `get_user_profile_with_invalid_token_returns_401`

验证结论：

> `GET /user/profile` 当前 Bearer Token 鉴权行为正确，已经能支撑客户端的“登录后获取当前用户资料”联调路径。
