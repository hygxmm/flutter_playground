# 烟花秀功能实现计划

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development（若当前环境允许显式使用子代理）或 superpowers:executing-plans 执行本计划。步骤使用复选框语法跟踪。

**Goal:** 为 Flutter 客户端新增一个具有庆典氛围的主页入口和独立烟花秀页面，支持点击屏幕触发五彩烟花，并保持代码结构清晰、可测试、可维护。

**Architecture:** 采用“应用壳层 + 首页 + 烟花页面 + 烟花场景引擎 + 自定义绘制”的拆分方式。页面负责布局和路由，场景负责状态与动画驱动，绘制器负责视觉呈现，随机参数由独立引擎统一生成，避免页面与特效计算耦合。

**Tech Stack:** Flutter、Dart、Material 3、CustomPainter、Ticker/AnimationController、flutter_test

---

## 文件结构与职责

**Create:**
- `client/lib/app/app_shell.dart`
  - 应用入口壳层，集中定义 `MaterialApp`、主题和路由。
- `client/lib/home/home_page.dart`
  - 新主页，负责欢迎文案、视觉背景、`烟花秀` 按钮和跳转。
- `client/lib/fireworks/firework_models.dart`
  - 烟花、粒子、调色板、阶段等数据模型。
- `client/lib/fireworks/firework_engine.dart`
  - 生成烟花参数并按时间计算发射、爆裂、余烬状态。
- `client/lib/fireworks/firework_painter.dart`
  - 使用 `CustomPainter` 绘制夜空、升空轨迹、爆炸粒子、余烬和光晕。
- `client/lib/fireworks/fireworks_scene.dart`
  - 接收点击位置、维护活跃烟花列表、驱动场景重绘。
- `client/lib/fireworks/fireworks_page.dart`
  - 烟花页骨架，包含返回按钮、提示文案与烟花场景。
- `client/test/home/fireworks_navigation_test.dart`
  - 主页入口和跳转测试。
- `client/test/fireworks/fireworks_page_test.dart`
  - 烟花页结构和点击交互测试。

**Modify:**
- `client/lib/main.dart`
  - 仅保留入口，委托给 `AppShell`。
- `client/test/widget_test.dart`
  - 删除默认计数器测试，改为更小的应用启动冒烟测试，或保留并转向新首页。
- `tasks/todo.md`
  - 随进度更新任务状态。

---

### Task 1: 重构应用入口并写首页跳转失败测试

**Files:**
- Create: `client/lib/app/app_shell.dart`
- Create: `client/lib/home/home_page.dart`
- Modify: `client/lib/main.dart`
- Create: `client/test/home/fireworks_navigation_test.dart`
- Modify: `client/test/widget_test.dart`

- [ ] **Step 1: 写主页入口与跳转失败测试**

```dart
testWidgets('主页展示烟花秀按钮并可跳转到烟花页', (tester) async {
  await tester.pumpWidget(const MyApp());

  expect(find.text('烟花秀'), findsOneWidget);

  await tester.tap(find.text('烟花秀'));
  await tester.pumpAndSettle();

  expect(find.text('点击夜空，点燃这一刻'), findsOneWidget);
});
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test client/test/home/fireworks_navigation_test.dart`

Expected:
- 因首页尚未改造或烟花页尚不存在而失败
- 失败原因应指向“找不到按钮”或“找不到目标页面文案”，而不是测试语法错误

- [ ] **Step 3: 最小化重构应用入口**

实现要点：
- `main.dart` 只保留 `runApp(const MyApp())`
- 新建 `AppShell` 统一定义应用标题、主题和命名路由
- 首页先接入新布局与 `烟花秀` 按钮
- 先让按钮能导航到一个最小可用的烟花页占位页面

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test client/test/home/fireworks_navigation_test.dart`

Expected:
- `1 passed`

- [ ] **Step 5: 更新任务清单**

修改 `tasks/todo.md`，将“编写失败测试”与“实现主页入口与烟花页”的对应子状态写清楚。

---

### Task 2: 写烟花页点击交互失败测试

**Files:**
- Create: `client/lib/fireworks/fireworks_page.dart`
- Create: `client/lib/fireworks/fireworks_scene.dart`
- Create: `client/test/fireworks/fireworks_page_test.dart`

- [ ] **Step 1: 写烟花页结构与点击接线失败测试**

```dart
testWidgets('烟花页点击场景后会记录一场烟花', (tester) async {
  await tester.pumpWidget(const MaterialApp(home: FireworksPage()));

  expect(find.text('点击夜空，点燃这一刻'), findsOneWidget);
  expect(find.byKey(const Key('fireworks-scene')), findsOneWidget);

  await tester.tap(find.byKey(const Key('fireworks-scene')));
  await tester.pump();

  expect(find.textContaining('烟花正在绽放'), findsOneWidget);
});
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test client/test/fireworks/fireworks_page_test.dart`

Expected:
- 因 `FireworksPage` 或场景状态提示尚未实现而失败

- [ ] **Step 3: 最小实现烟花页骨架**

实现要点：
- 页面包含返回按钮
- 页面包含标题或提示文案 `点击夜空，点燃这一刻`
- 场景区域使用明确的 `Key('fireworks-scene')`
- 首次点击后先让场景暴露一个可测试状态，例如辅助文案 `烟花正在绽放`

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test client/test/fireworks/fireworks_page_test.dart`

Expected:
- `1 passed`

---

### Task 3: 抽离烟花数据模型与引擎

**Files:**
- Create: `client/lib/fireworks/firework_models.dart`
- Create: `client/lib/fireworks/firework_engine.dart`
- Modify: `client/lib/fireworks/fireworks_scene.dart`

- [ ] **Step 1: 为烟花引擎补充单元级行为测试入口**

如果当前仓库还没有纯 Dart 测试目录，可直接在 `client/test/fireworks/fireworks_page_test.dart` 增加更稳定的非视觉断言，例如：

```dart
test('烟花引擎会生成带阶段与粒子的烟花实体', () {
  final engine = FireworkEngine();
  final show = engine.createShow(
    target: const Offset(120, 180),
    canvasSize: const Size(400, 800),
    seed: 7,
  );

  expect(show.stage, FireworkStage.launch);
  expect(show.particles, isNotEmpty);
});
```

- [ ] **Step 2: 运行测试确认失败**

Run: `flutter test client/test/fireworks`

Expected:
- 因模型或引擎尚未定义而失败

- [ ] **Step 3: 实现模型与引擎**

实现要点：
- 定义 `FireworkStage`
- 定义单次烟花实体，包括目标点、发射点、颜色、粒子列表、创建时间和总时长
- 引擎封装调色板与随机范围
- 随机值支持注入 `seed` 或 `Random`，便于测试稳定
- 将“阶段计算”和“视觉参数生成”从 widget 中拿出去

- [ ] **Step 4: 运行测试确认通过**

Run: `flutter test client/test/fireworks`

Expected:
- 引擎行为相关断言通过

---

### Task 4: 实现 CustomPainter 烟花渲染

**Files:**
- Create: `client/lib/fireworks/firework_painter.dart`
- Modify: `client/lib/fireworks/fireworks_scene.dart`
- Modify: `client/lib/fireworks/firework_engine.dart`

- [ ] **Step 1: 先让场景接入绘制器但保持测试稳定**

实现要点：
- `FireworksScene` 持有活跃烟花列表
- 使用 `CustomPaint` 渲染，不让测试直接依赖像素结果
- 场景上保留一个低侵入辅助状态文本，用于测试接线

- [ ] **Step 2: 实现升空、爆裂、余烬、光晕绘制**

绘制要求：
- 升空阶段有发光头部与细长拖尾
- 爆裂阶段有多束主粒子
- 余烬阶段有更细碎的粒子和透明度衰减
- 光晕要克制，避免把整个屏幕涂白

- [ ] **Step 3: 控制视觉风格**

实现要点：
- 默认调色板以暖金为主，洋红与青蓝点缀
- 背景保留夜空层次和少量朦胧光感
- 颜色随机必须从预设 palette 取样，不允许完全自由随机

- [ ] **Step 4: 运行烟花相关测试**

Run: `flutter test client/test/fireworks`

Expected:
- 所有交互与结构测试通过

---

### Task 5: 打磨主页视觉并移除默认模板痕迹

**Files:**
- Modify: `client/lib/home/home_page.dart`
- Modify: `client/lib/app/app_shell.dart`

- [ ] **Step 1: 改造主页为庆典欢迎页**

实现要点：
- 移除默认计数器、`FloatingActionButton` 和示例文案
- 使用深色背景、标题、副标题与 CTA 组织页面
- CTA `烟花秀` 做成更有质感的组件，可用 `Container` + `InkWell` + 渐变/阴影实现

- [ ] **Step 2: 确保响应式布局基本成立**

检查点：
- 窄屏下文字不溢出
- 主 CTA 不被裁切
- 页面上下留白合理

- [ ] **Step 3: 运行主页相关测试**

Run: `flutter test client/test/home`

Expected:
- 主页按钮与跳转测试通过

---

### Task 6: 全量验证与收尾

**Files:**
- Modify: `tasks/todo.md`
- Modify: `client/test/widget_test.dart`
- Review: `client/lib/**`

- [ ] **Step 1: 格式化代码**

Run: `dart format client/lib client/test`

Expected:
- 所有 Dart 文件被格式化，无报错

- [ ] **Step 2: 运行 Flutter 测试**

Run: `cd client && flutter test`

Expected:
- 全部测试通过

- [ ] **Step 3: 运行静态检查**

Run: `cd client && flutter analyze`

Expected:
- 无 analyzer 错误；若存在 warning，需要逐条判断是否必须修复

- [ ] **Step 4: 手动运行并检查关键路径**

Run: `cd client && flutter run`

检查点：
- 首页能看到庆典风格欢迎页
- 点击 `烟花秀` 能进入烟花页
- 连续点击多次时，烟花能正常叠加且无明显卡顿
- 返回首页路径正常

- [ ] **Step 5: 更新任务清单并准备汇报**

修改 `tasks/todo.md`：
- 标记所有子任务完成
- 若有未完成项或环境限制，明确记录

---

## 执行注意事项

- 严格按 TDD 顺序执行：先写失败测试，再实现，再验证通过。
- 控制单文件体积，`fireworks_scene.dart` 与 `firework_painter.dart` 不要承担彼此职责。
- 不引入额外第三方依赖，除非现有 Flutter 能力无法完成需求。
- 代码注释使用中文，只解释设计意图或关键计算原因，不写表面注释。
- 当前仓库没有 git 历史，本轮不强制执行提交步骤；若后续要提交，提交信息必须使用中文。

## 预期产出

- 一个风格明确、无默认模板味的 Flutter 首页
- 一个可点击释放烟花的独立烟花秀页面
- 一组稳定覆盖路由和交互接线的测试
- 一套职责清晰、后续容易继续扩展的烟花代码结构
