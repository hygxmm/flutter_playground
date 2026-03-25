# Client 前端开发游乐场实施计划

> **给自动化执行代理：** 必须使用 `subagent-driven-development` 或 `executing-plans` 执行本计划。所有步骤使用 `- [ ]` 复选框语法跟踪。提交信息必须使用中文。

**Goal:** 为 `client/` 建立一个 Android 优先、与正式产品完全隔离的 Flutter 开发游乐场骨架，并通过最小共享主题能力验证共享包边界可用。

**Architecture:** 保留现有 `client/` 作为正式产品 App；新增 `client/shared_ui/` 作为共享 UI 包；新增 `client/playground_app/` 作为独立 Android Flutter App。正式产品与游乐场都只通过本地 `path` 依赖接入 `shared_ui`，不互相引用。

**Tech Stack:** Flutter、Dart、Android、`flutter_test`、本地 `path` package 依赖、Shell 边界检查脚本

---

## Chunk 1: 骨架与最小共享能力

### Task 1: 创建 `shared_ui` 包骨架

**Files:**
- Create: `client/shared_ui/pubspec.yaml`
- Create: `client/shared_ui/analysis_options.yaml`
- Create: `client/shared_ui/lib/flash_im_shared_ui.dart`
- Create: `client/shared_ui/lib/theme/flash_im_theme.dart`
- Create: `client/shared_ui/test/theme/flash_im_theme_test.dart`

- [ ] **Step 1: 创建共享包目录并生成 Flutter package 骨架**

Run:

```bash
mkdir -p client/shared_ui
cd client/shared_ui
flutter create --template=package --project-name flash_im_shared_ui .
```

Expected:

- 生成 `pubspec.yaml`、`lib/`、`test/`
- `pubspec.yaml` 中包名为 `flash_im_shared_ui`

- [ ] **Step 2: 删除模板示例文件，保留最小共享包结构**

Run:

```bash
rm -rf client/shared_ui/example
```

Expected:

- `client/shared_ui/` 删除 `example/`
- 仅保留 package 所需最小骨架，例如 `pubspec.yaml`、`analysis_options.yaml`、`lib/`、`test/`、`.metadata`、`.gitignore`、`README.md`

- [ ] **Step 3: 写共享主题的失败测试**

Write `client/shared_ui/test/theme/flash_im_theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';

void main() {
  test('buildFlashImDarkTheme 保持既有视觉基线', () {
    final theme = buildFlashImDarkTheme();

    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.primary, const Color(0xFFF6C15A));
    expect(theme.colorScheme.surface, const Color(0xFF08111F));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF040912));
  });
}
```

- [ ] **Step 4: 运行共享包测试，确认当前失败**

Run:

```bash
cd client/shared_ui
flutter test test/theme/flash_im_theme_test.dart
```

Expected:

- FAIL
- 报错指向 `buildFlashImDarkTheme` 尚不存在或未导出

- [ ] **Step 5: 实现共享主题与导出入口**

Write `client/shared_ui/lib/theme/flash_im_theme.dart`:

```dart
import 'package:flutter/material.dart';

ThemeData buildFlashImDarkTheme() {
  final baseScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFFF6C15A),
    brightness: Brightness.dark,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: baseScheme.copyWith(
      primary: const Color(0xFFF6C15A),
      surface: const Color(0xFF08111F),
    ),
    scaffoldBackgroundColor: const Color(0xFF040912),
  );
}
```

Write `client/shared_ui/lib/flash_im_shared_ui.dart`:

```dart
export 'theme/flash_im_theme.dart';
```

- [ ] **Step 6: 重新运行共享包测试，确认通过**

Run:

```bash
cd client/shared_ui
flutter test test/theme/flash_im_theme_test.dart
```

Expected:

- PASS

- [ ] **Step 7: 提交共享包骨架**

Run:

```bash
git add client/shared_ui
git commit -m "创建 shared_ui 共享包骨架"
```

Expected:

- 生成一条只包含 `shared_ui` 骨架的提交

### Task 2: 让正式产品改为依赖 `shared_ui` 主题

**Files:**
- Modify: `client/pubspec.yaml`
- Modify: `client/lib/app/app_shell.dart`
- Test: `client/test/widget_test.dart`
- Test: `client/test/home/fireworks_navigation_test.dart`
- Test: `client/test/fireworks/fireworks_page_test.dart`

- [ ] **Step 1: 在正式产品中添加 `shared_ui` 的本地依赖**

Update `client/pubspec.yaml` dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  flash_im_shared_ui:
    path: ./shared_ui
```

- [ ] **Step 2: 同步正式产品依赖**

Run:

```bash
cd client
flutter pub get
```

Expected:

- 成功解析本地 `path` 依赖
- `pubspec.lock` 包含 `flash_im_shared_ui`

- [ ] **Step 3: 将现有主题提取改接共享包**

Update `client/lib/app/app_shell.dart`:

```dart
import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';
import 'package:flutter/material.dart';

import 'package:flash_im/fireworks/fireworks_page.dart';
import 'package:flash_im/home/home_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const homeRoute = '/';
  static const fireworksRoute = '/fireworks';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flash IM',
      theme: buildFlashImDarkTheme(),
      initialRoute: homeRoute,
      routes: {
        homeRoute: (context) => const HomePage(),
        fireworksRoute: (context) => const FireworksPage(),
      },
    );
  }
}
```

- [ ] **Step 4: 运行正式产品回归测试**

Run:

```bash
cd client
flutter test test/widget_test.dart
flutter test test/home/fireworks_navigation_test.dart
flutter test test/fireworks/fireworks_page_test.dart
```

Expected:

- 全部 PASS
- 首页文案与烟花页导航行为不变

- [ ] **Step 5: 提交正式产品共享主题接入**

Run:

```bash
git add client/pubspec.yaml client/pubspec.lock client/lib/app/app_shell.dart client/test
git commit -m "让正式应用接入 shared_ui 主题"
```

Expected:

- 形成一条只包含正式产品接入共享主题的提交

### Task 3: 创建 Android-only 的 `playground_app` 骨架

**Files:**
- Create: `client/playground_app/pubspec.yaml`
- Create: `client/playground_app/analysis_options.yaml`
- Create: `client/playground_app/lib/main.dart`
- Create: `client/playground_app/lib/app/playground_app.dart`
- Create: `client/playground_app/lib/registry/playground_entry.dart`
- Create: `client/playground_app/lib/registry/playground_registry.dart`
- Create: `client/playground_app/lib/scenes/showcase/showcase_home_page.dart`
- Create: `client/playground_app/lib/scenes/showcase/theme_preview_page.dart`
- Create: `client/playground_app/test/widget_test.dart`
- Create: `client/playground_app/android/...`（由 Flutter 命令生成）

- [ ] **Step 1: 创建游乐场目录并生成 Android App 骨架**

Run:

```bash
mkdir -p client/playground_app
cd client/playground_app
flutter create --platforms=android --project-name flash_im_playground --org com.hygx .
```

Expected:

- 生成 `pubspec.yaml`、`lib/`、`test/`、`android/`
- 不生成 `ios/`、`web/`、`windows/`、`linux/`、`macos/`

- [ ] **Step 2: 在游乐场中接入 `shared_ui` 本地依赖**

Update `client/playground_app/pubspec.yaml` dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  flash_im_shared_ui:
    path: ../shared_ui
```

- [ ] **Step 3: 同步游乐场依赖**

Run:

```bash
cd client/playground_app
flutter pub get
```

Expected:

- 成功解析 `../shared_ui`

- [ ] **Step 4: 先写游乐场首页的失败测试**

Write `client/playground_app/test/widget_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flash_im_playground/app/playground_app.dart';

void main() {
  testWidgets('游乐场启动后展示样例目录', (tester) async {
    await tester.pumpWidget(const PlaygroundApp());

    expect(find.text('Flash IM Playground'), findsOneWidget);
    expect(find.text('Theme Preview'), findsOneWidget);
  });
}
```

- [ ] **Step 5: 运行游乐场测试，确认当前失败**

Run:

```bash
cd client/playground_app
flutter test test/widget_test.dart
```

Expected:

- FAIL
- 报错指向 `PlaygroundApp` 或目录页尚未实现

- [ ] **Step 6: 实现游乐场 App 壳、registry 和首个样例页**

Write `client/playground_app/lib/main.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'app/playground_app.dart';

void main() {
  runApp(const PlaygroundApp());
}
```

Write `client/playground_app/lib/registry/playground_entry.dart`:

```dart
import 'package:flutter/widgets.dart';

class PlaygroundEntry {
  const PlaygroundEntry({
    required this.title,
    required this.description,
    required this.builder,
  });

  final String title;
  final String description;
  final WidgetBuilder builder;
}
```

Write `client/playground_app/lib/registry/playground_registry.dart`:

```dart
import 'package:flutter/widgets.dart';

import '../scenes/showcase/theme_preview_page.dart';
import 'playground_entry.dart';

final playgroundEntries = <PlaygroundEntry>[
  PlaygroundEntry(
    title: 'Theme Preview',
    description: '验证 shared_ui 输出的主题可被游乐场独立消费。',
    builder: (context) => const ThemePreviewPage(),
  ),
];
```

Write `client/playground_app/lib/scenes/showcase/theme_preview_page.dart`:

```dart
import 'package:flutter/material.dart';

class ThemePreviewPage extends StatelessWidget {
  const ThemePreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Theme Preview')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Primary', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(
              width: 120,
              height: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text('Surface', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Container(
              width: 120,
              height: 48,
              color: theme.colorScheme.surface,
            ),
          ],
        ),
      ),
    );
  }
}
```

Write `client/playground_app/lib/scenes/showcase/showcase_home_page.dart`:

```dart
import 'package:flutter/material.dart';

import '../../registry/playground_registry.dart';

class ShowcaseHomePage extends StatelessWidget {
  const ShowcaseHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Flash IM Playground')),
      body: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: playgroundEntries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final entry = playgroundEntries[index];

          return ListTile(
            title: Text(entry.title),
            subtitle: Text(entry.description),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: entry.builder),
              );
            },
          );
        },
      ),
    );
  }
}
```

Write `client/playground_app/lib/app/playground_app.dart`:

```dart
import 'package:flash_im_shared_ui/flash_im_shared_ui.dart';
import 'package:flutter/material.dart';

import '../scenes/showcase/showcase_home_page.dart';

class PlaygroundApp extends StatelessWidget {
  const PlaygroundApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flash IM Playground',
      theme: buildFlashImDarkTheme(),
      home: const ShowcaseHomePage(),
    );
  }
}
```

- [ ] **Step 7: 重新运行游乐场测试，确认通过**

Run:

```bash
cd client/playground_app
flutter test test/widget_test.dart
```

Expected:

- PASS

- [ ] **Step 8: 启动 Android 游乐场，做一次人工验证**

Run:

```bash
cd client/playground_app
ANDROID_DEVICE_ID="$(flutter devices | awk -F '•' '/android|Android/ {gsub(/^[ \t]+|[ \t]+$/, "", $2); print $2; exit}')"
test -n "$ANDROID_DEVICE_ID"
flutter run -d "$ANDROID_DEVICE_ID"
```

Expected:

- 能解析出至少一个 Android 设备或模拟器 id
- 应用可以在 Android 设备或模拟器启动
- 首页显示 `Flash IM Playground`
- 点击 `Theme Preview` 可以进入主题预览页

- [ ] **Step 9: 提交游乐场骨架**

Run:

```bash
git add client/playground_app
git commit -m "创建 Android 游乐场应用骨架"
```

Expected:

- 形成一条只包含游乐场骨架和首个样例页的提交

## Chunk 2: 边界保护与文档

### Task 4: 增加 import 边界检查脚本

**Files:**
- Create: `tools/check_client_playground_boundaries.sh`
- Create: `tools/verify_client_playground.sh`

- [ ] **Step 1: 编写非法 import 检查脚本**

Write `tools/check_client_playground_boundaries.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

CLIENT_PATH_DEPS="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/pubspec.yaml || true)"
PLAYGROUND_PATH_DEPS="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/playground_app/pubspec.yaml || true)"
SHARED_UI_PATH_DEPS="$(rg -n "^[[:space:]]+path:[[:space:]]+" client/shared_ui/pubspec.yaml || true)"

if [ "$(printf '%s\n' "$CLIENT_PATH_DEPS" | sed '/^$/d' | wc -l | tr -d ' ')" -ne 1 ]; then
  echo "client/pubspec.yaml 只能存在一个 path 依赖"
  exit 1
fi

if ! rg -n "^[[:space:]]+flash_im_shared_ui:[[:space:]]*$" client/pubspec.yaml >/dev/null; then
  echo "client/pubspec.yaml 必须声明 flash_im_shared_ui 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im_playground:[[:space:]]*$" client/pubspec.yaml >/dev/null; then
  echo "client/pubspec.yaml 不允许声明 flash_im_playground 依赖"
  exit 1
fi

if ! printf '%s\n' "$CLIENT_PATH_DEPS" | rg -q "path:[[:space:]]+\\./shared_ui$"; then
  echo "client/pubspec.yaml 中唯一允许的 path 依赖必须是 ./shared_ui"
  exit 1
fi

if [ "$(printf '%s\n' "$PLAYGROUND_PATH_DEPS" | sed '/^$/d' | wc -l | tr -d ' ')" -ne 1 ]; then
  echo "playground_app/pubspec.yaml 只能存在一个 path 依赖"
  exit 1
fi

if ! rg -n "^[[:space:]]+flash_im_shared_ui:[[:space:]]*$" client/playground_app/pubspec.yaml >/dev/null; then
  echo "playground_app/pubspec.yaml 必须声明 flash_im_shared_ui 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im:[[:space:]]*$" client/playground_app/pubspec.yaml >/dev/null; then
  echo "playground_app/pubspec.yaml 不允许声明正式产品依赖"
  exit 1
fi

if ! printf '%s\n' "$PLAYGROUND_PATH_DEPS" | rg -q "path:[[:space:]]+\\.\\./shared_ui$"; then
  echo "playground_app/pubspec.yaml 中唯一允许的 path 依赖必须是 ../shared_ui"
  exit 1
fi

if [ -n "$SHARED_UI_PATH_DEPS" ]; then
  echo "shared_ui/pubspec.yaml 不允许声明 path 依赖"
  exit 1
fi

if rg -n "^[[:space:]]+flash_im:[[:space:]]*$|^[[:space:]]+flash_im_playground:[[:space:]]*$" client/shared_ui/pubspec.yaml >/dev/null; then
  echo "shared_ui/pubspec.yaml 不允许声明正式产品或游乐场依赖"
  exit 1
fi

if rg -n "package:flash_im_playground/" client/lib client/test >/dev/null; then
  echo "正式产品代码不允许依赖 playground_app"
  exit 1
fi

if rg -n "\\.\\./playground_app/|\\.\\./\\.\\./playground_app/|\\.\\./shared_ui/|\\.\\./\\.\\./shared_ui/" client/lib client/test >/dev/null; then
  echo "正式产品代码不允许通过相对路径依赖 playground_app 或 shared_ui 源码目录"
  exit 1
fi

if rg -n "package:flash_im/|package:flash_im_playground/" client/shared_ui/lib client/shared_ui/test >/dev/null; then
  echo "shared_ui 不允许依赖正式产品包"
  exit 1
fi

if rg -n "\\.\\./\\.\\./lib/|\\.\\./\\.\\./playground_app/" client/shared_ui/lib client/shared_ui/test >/dev/null; then
  echo "shared_ui 不允许通过相对路径跨目录依赖正式产品或游乐场"
  exit 1
fi

if rg -n "package:flash_im/" client/playground_app/lib client/playground_app/test >/dev/null; then
  echo "playground_app 不允许直接依赖正式产品包"
  exit 1
fi

if rg -n "\\.\\./\\.\\./lib/|\\.\\./shared_ui/|\\.\\./\\.\\./shared_ui/" client/playground_app/lib client/playground_app/test >/dev/null; then
  echo "playground_app 不允许通过相对路径跨目录依赖正式产品或 shared_ui 源码目录"
  exit 1
fi

echo "边界检查通过"
```

- [ ] **Step 2: 为脚本赋执行权限并运行验证**

Run:

```bash
chmod +x tools/check_client_playground_boundaries.sh
./tools/check_client_playground_boundaries.sh
```

Expected:

- 输出 `边界检查通过`

- [ ] **Step 3: 编写统一验证脚本，作为本地与 CI 的统一入口**

Write `tools/verify_client_playground.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

./tools/check_client_playground_boundaries.sh

(
  cd client/shared_ui
  flutter test
)

(
  cd client/playground_app
  flutter test
)

(
  cd client
  flutter test test/widget_test.dart
  flutter test test/home/fireworks_navigation_test.dart
  flutter test test/fireworks/fireworks_page_test.dart
)

echo "client 游乐场相关验证通过"
```

- [ ] **Step 4: 为统一验证脚本赋执行权限并运行**

Run:

```bash
chmod +x tools/verify_client_playground.sh
./tools/verify_client_playground.sh
```

Expected:

- 边界检查 PASS
- `shared_ui` 测试 PASS
- `playground_app` 测试 PASS
- `client` 相关回归测试 PASS
- 输出 `client 游乐场相关验证通过`

- [ ] **Step 5: 提交边界与统一验证脚本**

Run:

```bash
git add tools/check_client_playground_boundaries.sh tools/verify_client_playground.sh
git commit -m "增加前端游乐场边界校验脚本"
```

Expected:

- 形成一条包含边界门禁和统一验证入口的提交

### Task 5: 补充正式文档

**Files:**
- Create: `docs/develop/client-playground.md`

- [ ] **Step 1: 编写游乐场开发文档**

Write `docs/develop/client-playground.md`，至少覆盖：

```md
# client 前端开发游乐场

## 目录结构
- `client/`：正式产品 App
- `client/shared_ui/`：共享 UI 包
- `client/playground_app/`：Android 优先的游乐场 App

## 运行命令
- 正式产品：在 `client/` 下执行 `flutter run`
- 游乐场：先执行 `flutter devices` 确认设备，再在 `client/playground_app/` 下执行 `flutter run -d <android-device-id>`
- 共享包测试：在 `client/shared_ui/` 下执行 `flutter test`

## 边界约束
- 正式产品不得依赖 `playground_app`
- `playground_app` 不得直接依赖正式产品
- 共享能力统一沉淀到 `shared_ui`

## 边界检查
- 在仓库根目录执行 `./tools/check_client_playground_boundaries.sh`

## 统一验证入口
- 在仓库根目录执行 `./tools/verify_client_playground.sh`

## 验证记录
- 记录执行日期
- 记录执行命令
- 记录 PASS/FAIL 结论
- 若失败，记录失败命令和修复说明
```

- [ ] **Step 2: 运行统一验证脚本，并记录验证结果**

Run:

```bash
./tools/verify_client_playground.sh
```

Expected:

- 统一验证脚本 PASS
- 边界检查和三组测试均被自动执行
- 可直接作为后续 CI 调用入口

- [ ] **Step 3: 将验证证据写回正式文档**

Run:

```bash
python - <<'PY'
from datetime import date
from pathlib import Path

doc = Path("docs/develop/client-playground.md")
content = doc.read_text()
marker = "\n## 最近一次验证记录\n"
if marker in content:
    content = content.split(marker)[0].rstrip() + "\n"

content += f"""

## 最近一次验证记录
- 日期：{date.today().isoformat()}
- 执行命令：`./tools/verify_client_playground.sh`
- 结果：PASS
- 备注：本次阶段一骨架、边界门禁和测试验证通过
"""

doc.write_text(content)
PY
```

Expected:

- 文档末尾写入真实执行日期
- 验证命令和 PASS 结果被写入正式文档

- [ ] **Step 4: 提交文档与最终验证结果**

Run:

```bash
git add docs/develop/client-playground.md
git add client/pubspec.yaml client/pubspec.lock client/lib/app/app_shell.dart
git add client/test/widget_test.dart client/test/home/fireworks_navigation_test.dart client/test/fireworks/fireworks_page_test.dart
git add client/shared_ui
git add client/playground_app
git add tools/check_client_playground_boundaries.sh tools/verify_client_playground.sh
git commit -m "补充前端游乐场开发文档"
```

Expected:

- 文档与最终校验状态被纳入版本控制

## 完成标准

- [ ] `client/shared_ui/` 可独立执行 `flutter test`
- [ ] `client/` 已通过 `path` 依赖接入 `shared_ui`
- [ ] `client/playground_app/` 可在 Android 独立启动
- [ ] 游乐场首页至少包含一个通过共享主题能力验证的样例页
- [ ] 非法 import 检查脚本可运行并通过
- [ ] 运行说明和边界约束已写入正式文档

## 执行顺序建议

1. 先完成 Chunk 1，确保三层结构都能工作
2. 再完成 Chunk 2，补齐边界保护和文档
3. 所有验证通过后，再考虑第二阶段是否抽取更多共享能力
