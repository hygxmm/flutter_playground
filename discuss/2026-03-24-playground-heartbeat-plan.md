# Playground 心跳通信实施计划

> **给自动化执行代理：** 必须按小步快跑方式执行本计划。所有步骤使用 `- [ ]` 复选框语法跟踪。提交信息必须使用中文。

**Goal:** 在 `client/playground_app` 中新增一个“心跳通信”测试模块，支持 WebSocket 连接状态展示、消息发送与回包、日志面板，以及仅针对异常断开的自动重连。

**Architecture:** 沿用现有 `conversation` 模块的分层组织，在 `heartbeat` 场景下拆分实体、网络层、仓储、控制器、页面与组件。控制器负责状态流转与自动重连，页面仅消费状态并渲染交互。

**Tech Stack:** Flutter、Dart、`flutter_test`、现有 `dio` 配置层、WebSocket 客户端、`ChangeNotifier`

---

### Task 1: 建立心跳通信数据与状态抽象

**Files:**
- Create: `client/playground_app/lib/scenes/heartbeat/entities/heartbeat_connection_status.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/entities/heartbeat_log_entry.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/controller/heartbeat_view_state.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/network/heartbeat_api.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/repositories/heartbeat_repository.dart`
- Test: `client/playground_app/test/scenes/heartbeat/repositories/heartbeat_repository_test.dart`

- [ ] 梳理 `conversation` 与 `app_update` 目录命名，确定 `heartbeat` 的文件边界
- [ ] 先写仓储或数据抽象测试，覆盖事件映射与基础错误分支
- [ ] 运行对应测试，确认当前失败
- [ ] 实现连接状态、日志模型、WebSocket API 抽象与仓储接口
- [ ] 重新运行该组测试，确认通过

### Task 2: 实现控制器与自动重连策略

**Files:**
- Create: `client/playground_app/lib/scenes/heartbeat/controller/heartbeat_controller.dart`
- Test: `client/playground_app/test/scenes/heartbeat/controller/heartbeat_controller_test.dart`

- [ ] 先写控制器失败测试，覆盖首屏连接、连接成功、手动断开、异常断开重连、发送消息追加日志
- [ ] 运行控制器测试，确认当前失败
- [ ] 实现控制器、重连定时调度与手动断开保护逻辑
- [ ] 重新运行控制器测试，确认通过

### Task 3: 实现页面与组件

**Files:**
- Create: `client/playground_app/lib/scenes/heartbeat/page/heartbeat_page.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/widgets/heartbeat_status_card.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/widgets/heartbeat_action_panel.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/widgets/heartbeat_log_panel.dart`
- Create: `client/playground_app/lib/scenes/heartbeat/widgets/heartbeat_log_tile.dart`
- Test: `client/playground_app/test/scenes/heartbeat/page/heartbeat_page_test.dart`

- [ ] 先写页面失败测试，覆盖三种状态文案、按钮可用性与日志渲染
- [ ] 运行页面测试，确认当前失败
- [ ] 实现状态卡片、操作区、日志面板与页面骨架
- [ ] 重新运行页面测试，确认通过

### Task 4: 接入 playground 首页入口与模块导出

**Files:**
- Create: `client/playground_app/lib/scenes/heartbeat/heartbeat.dart`
- Modify: `client/playground_app/lib/registry/playground_registry.dart`
- Modify: `client/playground_app/lib/scenes/showcase/showcase_home_page.dart`
- Modify: `client/playground_app/test/widget_test.dart`

- [ ] 在 `playground_registry` 中注册“心跳通信”入口
- [ ] 统一导出 `heartbeat` 模块公共入口
- [ ] 补齐首页或入口相关测试
- [ ] 运行入口相关测试，确认通过

### Task 5: 回归验证与整理

**Files:**
- Modify: `tasks/todo.md`

- [ ] 运行 `dart format lib test`
- [ ] 运行 `flutter test`
- [ ] 运行 `flutter analyze`
- [ ] 记录验证结果与剩余风险
