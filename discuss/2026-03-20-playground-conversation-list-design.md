# playground 会话列表页设计

## 背景

当前 `client/playground_app/` 已经具备 `conversation` 数据层示例，但还没有把接口结果落到视图层。用户希望结合参考截图，为 playground 补一个会话列表页，并要求结构分层合理。

## 已确认范围

- 只实现会话列表页主体
- 顶部和底部导航先简化处理
- 页面进入后自动发起网络请求
- 首屏加载使用骨架屏，而不是居中 loading
- 继续复用当前已实现的 `ConversationRepository`

## 分层方案

### 页面层

- `ConversationPage` 只负责场景入口与页面框架
- 页面不直接请求接口，只依赖控制器与状态视图

### 控制器层

- `ConversationController` 负责自动加载、重试和状态切换
- 通过 `ChangeNotifier` 向页面输出状态

### 状态层

- `ConversationViewState` 统一描述 `loading / success / empty / error`
- 页面只根据状态渲染，不手写分散的布尔分支

### 组件层

- `ConversationListView` 负责成功态列表
- `ConversationListItem` 负责单条会话布局
- `ConversationAvatar` 负责头像占位样式
- `ConversationStateView` 负责骨架、空态和错误态
- `ConversationLoadingList` 负责骨架屏列表

## 视觉方向

- 白色背景和浅灰分割线，尽量贴近参考截图的轻量列表感
- 标题使用高对比深色文字
- 摘要、时间使用更浅层级的灰色
- 左侧头像使用占位图风格，不引入真实图片资源
- 群聊标题优先使用分组头像占位，普通会话使用单人头像占位

## 交互与状态

- 进入页面后立即加载
- 加载中显示 8 到 10 条骨架项
- 成功后显示会话列表
- 失败后显示错误信息和重试按钮
- 空列表显示空态文案

## 测试策略

- 控制器单测覆盖成功、空态和失败状态切换
- 页面组件测试覆盖：
  - 首屏骨架
  - 请求成功后渲染列表
  - 请求失败后展示错误并支持重试
- 保持 `playground_registry` 接入后，主页测试同步更新
