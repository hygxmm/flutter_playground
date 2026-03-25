# Playground 会话列表页实施计划

> **给自动化执行代理：** 必须按小步快跑方式执行本计划。所有步骤使用 `- [ ]` 复选框语法跟踪。提交信息必须使用中文。

**Goal:** 在 `client/playground_app` 中实现一个自动加载远程会话数据的列表页，并用骨架屏、错误态和重试机制完成最小可用视图闭环。

**Architecture:** 页面层只负责场景与布局，控制器负责请求与状态切换，仓储层继续复用现有 `conversation` 数据层。成功态、骨架态和错误态分别拆成独立 widget，避免页面文件膨胀。

**Tech Stack:** Flutter、Dart、`flutter_test`、现有 `dio` 数据层、`ChangeNotifier`

---

### Task 1: 补齐会话页状态层与控制器

**Files:**
- Create: `client/playground_app/lib/scenes/conversation/controller/conversation_view_state.dart`
- Create: `client/playground_app/lib/scenes/conversation/controller/conversation_controller.dart`
- Modify: `client/playground_app/lib/scenes/conversation/repositories/conversation_repository.dart`
- Test: `client/playground_app/test/scenes/conversation/controller/conversation_controller_test.dart`

- [ ] 先写控制器失败测试，覆盖成功、空态和错误三种状态
- [ ] 运行控制器测试，确认当前失败
- [ ] 增加仓储抽象接口与控制器实现
- [ ] 重新运行控制器测试，确认通过

### Task 2: 实现会话列表页与状态组件

**Files:**
- Create: `client/playground_app/lib/scenes/conversation/page/conversation_page.dart`
- Create: `client/playground_app/lib/scenes/conversation/widgets/conversation_avatar.dart`
- Create: `client/playground_app/lib/scenes/conversation/widgets/conversation_list_item.dart`
- Create: `client/playground_app/lib/scenes/conversation/widgets/conversation_list_view.dart`
- Create: `client/playground_app/lib/scenes/conversation/widgets/conversation_loading_list.dart`
- Create: `client/playground_app/lib/scenes/conversation/widgets/conversation_state_view.dart`
- Test: `client/playground_app/test/scenes/conversation/page/conversation_page_test.dart`

- [ ] 先写页面失败测试，覆盖首屏骨架、成功列表、失败重试
- [ ] 运行页面测试，确认当前失败
- [ ] 实现页面和状态组件
- [ ] 重新运行页面测试，确认通过

### Task 3: 接入 playground 入口并回归

**Files:**
- Modify: `client/playground_app/lib/registry/playground_registry.dart`
- Modify: `client/playground_app/lib/scenes/conversation/conversation.dart`
- Modify: `client/playground_app/test/widget_test.dart`

- [ ] 将会话列表页加入 playground 目录
- [ ] 更新导出入口和主页测试
- [ ] 运行格式化、全量测试和静态检查
