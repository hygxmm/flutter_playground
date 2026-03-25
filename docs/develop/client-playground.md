# client 前端开发游乐场

## 目录结构

- `client/`：正式产品 App
- `client/shared_ui/`：共享 UI 包
- `client/playground_app/`：包含 Android 与 iOS 平台工程的游乐场 App

## 运行命令

- 正式产品：在 `client/` 下执行 `flutter run`
- 游乐场：先执行 `flutter devices` 确认设备，再在 `client/playground_app/` 下执行 `flutter run -d <android-device-id>`
- 共享包测试：在 `client/shared_ui/` 下执行 `flutter test`

## 边界约束

- 正式产品不得依赖 `playground_app`
- 正式产品不得包含烟花秀等游乐场项目代码
- `playground_app` 不得直接依赖正式产品
- 共享能力统一沉淀到 `shared_ui`
- `shared_ui` 不得反向依赖正式产品或游乐场
- `烟花秀` 仅存在于 `client/playground_app/`
- `应用更新系统` 仅存在于 `client/playground_app/`
- Android 端更新只命中本机品牌应用商店，不遍历无关商店
- Android / HarmonyOS 在缺少品牌商店配置时回退到 APK 应用内下载与安装

## 边界检查

- 在仓库根目录执行 `./tools/check_client_playground_boundaries.sh`

## 统一验证入口

- 在仓库根目录执行 `./tools/verify_client_playground.sh`

## 验证记录

- 记录执行日期
- 记录执行命令
- 记录 PASS/FAIL 结论
- 若失败，记录失败命令、报错摘要和修复说明

## 最近一次验证记录

- 日期：2026-03-24
- 执行命令：`flutter test`、`flutter analyze`、`flutter build apk --debug`
- 结果：PASS
- 备注：游乐场新增应用更新系统场景，并补齐 iOS 平台工程；`flutter build ios --simulator` 因当前环境缺少 `xcodebuild` 未完成
