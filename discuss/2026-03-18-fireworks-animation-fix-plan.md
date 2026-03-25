# 烟花动画问题修复计划

> **For agentic workers:** REQUIRED: Use superpowers:executing-plans 执行本计划。步骤使用复选框语法跟踪。

**Goal:** 修复 Flutter 前端烟花动画中“升空过快、到顶延迟爆炸、单束烟花出现双重爆炸”的表现问题，并补充对应回归测试。

**Architecture:** 保持现有 `FireworkEngine + FireworkPainter + FireworksScene` 分层不变，仅调整时间模型、升空轨迹和阶段绘制边界。引擎负责保证“目标点即最高点且到顶即炸”，绘制器负责保证主爆裂与余烬阶段互斥，避免同一束烟花在相邻阶段叠画出双重爆炸。

**Tech Stack:** Flutter、Dart、CustomPainter、flutter_test

---

## 文件结构与职责

**Modify:**
- `client/lib/fireworks/firework_models.dart`
  - 收紧烟花阶段配置，移除不再需要的爆炸前停顿时长字段。
- `client/lib/fireworks/firework_engine.dart`
  - 调整升空时长、重写升空轨迹计算、更新阶段切换边界与总时长。
- `client/lib/fireworks/firework_painter.dart`
  - 调整阶段绘制互斥关系，避免主爆裂与余烬在同一阶段同时出现。
- `client/test/fireworks/fireworks_page_test.dart`
  - 新增“到顶即炸”“目标点即最高点”“升空末段减速”的回归测试。
- `tasks/todo.md`
  - 记录本次修复任务与验证结果。

## Task 1: 写出失败测试锁定动画回归

**Files:**
- Modify: `client/test/fireworks/fireworks_page_test.dart`

- [ ] **Step 1: 为到顶即炸补充失败测试**

```dart
test('烟花在升空结束时立即进入爆炸阶段', () {
  final engine = FireworkEngine();
  final show = engine.createShow(
    target: const Offset(120, 180),
    canvasSize: const Size(400, 800),
    seed: 7,
  );

  expect(engine.resolveStage(show, show.launchDuration), FireworkStage.burst);
});
```

- [ ] **Step 2: 为目标点即最高点补充失败测试**

```dart
test('烟花在爆炸前不会越过目标点再回落', () {
  final engine = FireworkEngine();
  final show = engine.createShow(
    target: const Offset(120, 180),
    canvasSize: const Size(400, 800),
    seed: 7,
  );

  final nearApex = engine.currentLaunchPoint(
    show,
    Duration(
      microseconds: (show.launchDuration.inMicroseconds * 0.95).round(),
    ),
  );

  expect(nearApex.dy, greaterThan(show.target.dy));
});
```

- [ ] **Step 3: 运行测试确认失败**

Run: `cd client && flutter test test/fireworks/fireworks_page_test.dart`

Expected:
- 因当前实现仍保留爆炸前停顿，`resolveStage` 断言失败
- 或因当前升空轨迹在目标点前已越过最高点，导致 `nearApex.dy` 断言失败

## Task 2: 最小实现引擎修复

**Files:**
- Modify: `client/lib/fireworks/firework_models.dart`
- Modify: `client/lib/fireworks/firework_engine.dart`

- [ ] **Step 1: 移除爆炸前停顿**
- [ ] **Step 2: 拉长升空时长并调整总时长**
- [ ] **Step 3: 将升空轨迹改为“目标点即最高点”的减速轨迹**
- [ ] **Step 4: 运行烟花测试确认通过**

Run: `cd client && flutter test test/fireworks/fireworks_page_test.dart`

Expected:
- 回归测试通过

## Task 3: 收紧绘制阶段，移除双重爆炸观感

**Files:**
- Modify: `client/lib/fireworks/firework_painter.dart`

- [ ] **Step 1: 让主爆裂只出现在 burst 阶段**
- [ ] **Step 2: 让余烬层只出现在 embers / fade 阶段需要的残留效果里**
- [ ] **Step 3: 保持视觉层次，但去掉“粗一层、细一层”的重复爆炸**

## Task 4: 完整验证与任务收尾

**Files:**
- Modify: `tasks/todo.md`

- [ ] **Step 1: 运行格式化**

Run: `cd client && dart format lib/fireworks test/fireworks`

- [ ] **Step 2: 运行测试**

Run: `cd client && flutter test test/fireworks/fireworks_page_test.dart`

- [ ] **Step 3: 运行全量 Flutter 测试**

Run: `cd client && flutter test`

- [ ] **Step 4: 更新任务清单**
