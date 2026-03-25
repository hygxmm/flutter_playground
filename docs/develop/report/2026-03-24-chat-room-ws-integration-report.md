# 聊天室 WebSocket 与 JWT 认证整合汇报

## 1. 目标与范围

本次工作将仓库中原本独立存在的两块能力完成整合：

- JWT 用户认证
- WebSocket 心跳通信

最终交付的是一个新的前端 playground 入口，支持以下完整链路：

1. 用户通过手机号验证码登录，获取并持久化 JWT
2. 登录成功后进入带底部导航的 IM 演示壳层
3. 聊天室页面建立 `/chat_room/ws` 连接
4. WebSocket 建立后立即发送 `AUTH` 消息完成鉴权
5. 鉴权成功后进入心跳保活与公共聊天室消息广播阶段
6. “我的”页面展示当前用户资料与退出登录能力

本次范围明确限定为单公共聊天室，仅做在线广播，不做消息持久化和 refresh token。

## 2. 后端实现

## 2.1 新增模块

新增 `server/src/chat_room/` 模块：

- `protocol.rs`
  - 定义聊天室客户端与服务端 JSON 协议
- `state.rs`
  - 维护进程内在线连接集合
  - 提供连接注册、移除与广播能力
- `handler.rs`
  - 实现 `/chat_room/ws` 路由处理器
  - 负责鉴权、消息解析、心跳响应与广播

## 2.2 状态接线

在 `server/src/app.rs` 中新增了 `AppState`：

- `auth_state`
- `chat_room_state`

这样认证接口与聊天室 WebSocket 可以共享同一份用户状态，确保通过短信登录拿到的 JWT 能直接用于聊天室鉴权。

同时新增了：

- `GET /chat_room/ws`

旧的 `/ws` 仍然保留，用于原有 echo/心跳 playground，不受本次整合影响。

## 2.3 聊天室协议

客户端消息：

- `AUTH`
- `PING`
- `CHAT_SEND`

服务端消息：

- `AUTH_OK`
- `AUTH_FAIL`
- `PONG`
- `CHAT_MESSAGE`
- `SYSTEM_NOTICE`

实现上采用“连接建立后首帧 `AUTH`”方案，而不是依赖握手时的 Header，这样更适合后续 IM 协议扩展，也更容易在 Flutter 和浏览器端保持一致。

## 3. 前端实现

## 3.1 新增场景

在 `client/playground_app` 中新增：

- `scenes/chat_room/`
  - 聊天室 WebSocket API、仓储、控制器与状态模型
- `scenes/im_playground/`
  - 登录态管理
  - 双 tab 主壳层
  - 微信风格聊天室页面
  - 微信风格“我的”页面

## 3.2 页面结构

新的 playground 入口为：

- `聊天室整合演示`

主界面包含两个底部 tab：

- 聊天室
- 我的

其中：

- 聊天室页负责展示消息流、连接状态、输入框和发送按钮
- 我的页负责展示头像、昵称、手机号、用户 ID、JWT 状态和退出登录按钮

## 3.3 视觉方向

整体视觉采用接近微信的浅色移动端风格：

- 主色使用微信绿色
- 页面背景采用浅灰白
- 导航和卡片尽量克制
- 聊天气泡区分“自己”和“他人”

本次没有做像素级复刻，而是保持“参考微信的产品气质”，同时适配当前 playground 的演示属性。

## 4. 测试与验证

## 4.1 后端

新增测试：

- `server/tests/chat_room_ws.rs`

覆盖场景：

- 未鉴权发送聊天室消息会被拒绝
- 非法 JWT 会收到 `AUTH_FAIL`
- 合法 JWT 会收到 `AUTH_OK`
- 两个已鉴权连接之间可以完成聊天室广播

## 4.2 前端

新增测试：

- `test/scenes/chat_room/repositories/chat_room_repository_test.dart`
- `test/scenes/chat_room/controller/chat_room_controller_test.dart`
- `test/scenes/im_playground/page/im_playground_page_test.dart`

覆盖场景：

- WebSocket 连接后先发送 `AUTH`
- `AUTH_OK` 后进入已连接状态
- 收到聊天室广播后追加消息
- 异常断线后自动重连
- 无会话时展示登录页
- 登录成功后进入双 tab 主壳层
- 退出登录后回到登录页

## 5. 已知限制

- 当前聊天室仅做进程内内存广播，不支持多实例共享在线状态
- 不保存历史消息，刷新或重连后不会恢复先前聊天记录
- 未实现 refresh token 和 token 过期刷新
- 心跳策略为固定周期，尚未做网络环境自适应优化

## 6. 后续建议

- 引入最近消息缓存或历史拉取接口，提升聊天室可用性
- 为 JWT 增加 refresh token 流程
- 在服务端补充鉴权超时和更明确的关闭码
- 为聊天室页面补充真实头像、时间分组和发送失败态
- 如果后续要接近正式 IM，可继续增加房间模型、会话列表联动和消息持久化
