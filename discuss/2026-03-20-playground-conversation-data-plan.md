# playground conversation 数据层实施计划

## 目标

- 在 `client/playground_app/` 中新增一个可独立复用的 `conversation` 数据层示例
- 使用 `dio` 发起 `GET /conversation` 请求
- 把基础地址从实现中抽离，支持通过配置替换 IP 和端口
- 通过实体类、请求层、仓储层分层组织代码
- 为实体解析、请求请求和仓储映射补充可独立运行的测试

## 范围

本次只实现数据层，不新增 playground 页面、不增加展示入口、不引入状态管理。

## 文件规划

### 新增

- `client/playground_app/lib/scenes/conversation/conversation.dart`
- `client/playground_app/lib/scenes/conversation/entities/conversation_item.dart`
- `client/playground_app/lib/scenes/conversation/network/playground_api_config.dart`
- `client/playground_app/lib/scenes/conversation/network/conversation_api.dart`
- `client/playground_app/lib/scenes/conversation/repositories/conversation_repository.dart`
- `client/playground_app/test/scenes/conversation/entities/conversation_item_test.dart`
- `client/playground_app/test/scenes/conversation/network/conversation_api_test.dart`
- `client/playground_app/test/scenes/conversation/repositories/conversation_repository_test.dart`

### 修改

- `client/playground_app/pubspec.yaml`
- `client/playground_app/pubspec.lock`
- `tasks/todo.md`

## 分层职责

### 实体层

- `ConversationItem` 只负责描述会话数据和 JSON 解析
- 当字段缺失或类型错误时，抛出带字段上下文的 `FormatException`

### 配置层

- `PlaygroundApiConfig` 负责提供 `baseUrl`
- 默认值保留为 `http://127.0.0.1:3001`
- 测试和调用方都可通过构造参数覆盖

### 请求层

- `ConversationApi` 只负责 HTTP 通信和基础响应结构校验
- 当响应根节点不是数组时，抛出 `FormatException`

### 仓储层

- `ConversationRepository` 对外暴露 `fetchConversations`
- 负责把原始响应映射为 `List<ConversationItem>`

## TDD 顺序

1. 先写实体解析测试，覆盖成功解析与字段错误
2. 再写请求层测试，覆盖成功响应与错误结构
3. 再写仓储层测试，覆盖实体映射
4. 运行测试确认失败
5. 实现最小代码直至测试通过
6. 运行格式化、测试和静态检查

## 验证命令

- `cd client/playground_app && flutter test test/scenes/conversation`
- `cd client/playground_app && dart format lib test`
- `cd client/playground_app && flutter analyze`
