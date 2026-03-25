# `POST /auth/sms` 验证文档

## 1. 接口用途

发送模拟短信验证码。  
Playground 阶段不会真的发短信，而是直接在响应体里返回 6 位随机验证码，方便后续登录接口联调。

## 2. 前置条件

- 本地 Rust 后端已启动
- 当前实现固定监听 `http://127.0.0.1:3001`
- 请求头需携带 `Content-Type: application/json`

如果 `3001` 端口已被别的程序占用，`curl` 命令会打到错误的服务上，需先确认当前端口确实由 `server/` 提供。

## 3. 成功场景测试 Curl

```bash
curl -i -X POST "http://127.0.0.1:3001/auth/sms" \
  -H "Content-Type: application/json" \
  -d '{"phone":"13800138000"}'
```

## 4. 成功场景预期结果

状态码：

```text
HTTP/1.1 200 OK
```

响应体示例：

```json
{
  "code": "123456"
}
```

说明：

- `code` 一定是 6 位字符串
- 每次请求返回的验证码都可能不同
- 当前实现会把验证码保存到内存，有效期 5 分钟

## 5. 失败场景测试 Curl

```bash
curl -i -X POST "http://127.0.0.1:3001/auth/sms" \
  -H "Content-Type: application/json" \
  -d '{"phone":""}'
```

## 6. 失败场景预期结果

状态码：

```text
HTTP/1.1 400 Bad Request
```

当前实现没有自定义错误 JSON，返回体可以为空。

## 7. 本次结果汇报

本接口当前代码行为已经由自动化测试覆盖，验证点包括：

- 返回状态码为 `200`
- 返回字段 `code`
- `code` 长度为 6
- `code` 全部由数字组成

对应测试文件：

- [auth_api.rs](/Volumes/D/codex+gpt-5.4+superpowers/server/tests/auth_api.rs)

对应测试名：

- `post_auth_sms_returns_six_digit_code`

验证结论：

> `POST /auth/sms` 当前实现符合 playground 预期，可作为后续 `/auth/login` 的前置接口使用。
