# playground_app 应用更新系统设计

## 1. 背景与目标

`client/playground_app/` 当前已经承担了网络请求、场景目录和动画演示等实验能力，适合作为“App 更新系统”的完整演练载体。本设计的目标是：

- 在 `server/` 中提供统一更新配置接口
- 在 `client/playground_app/` 中提供一条完整更新链路
- iOS 优先跳转 `App Store`
- Android 按本机品牌只命中对应应用商店
- HarmonyOS 优先跳转华为应用市场
- Android / HarmonyOS 在没有对应品牌商店配置时，回退到 APK 应用内下载并拉起安装
- 对强更、软更、权限引导、失败重试做完整状态覆盖

本设计强调“策略由后端配置、执行由客户端决定”，避免把设备事实判断错误地下沉到后端。

## 2. 当前约束

- `client/playground_app/` 当前已有 Android 工程目录，但没有 `ios/` 工程目录。
- 这意味着：
  - 服务端接口与 Dart 层设计需要同时支持 iOS / Android / HarmonyOS
  - Android / HarmonyOS 能在本次方案中完整落地
  - iOS 需要在实施阶段补齐 `client/playground_app/ios/` 平台工程后才能完成真机链路验证
- `client/playground_app/` 已有网络层、场景注册表和 widget test，适合沿用现有模式扩展。
- `server/` 当前使用 `axum` 提供简单 JSON 接口与测试，适合继续追加一个更新接口。

## 3. 方案原则

- 后端负责更新策略，不负责 Android 商店排序。
- 客户端负责基于本机平台和品牌执行跳转或下载。
- Android 端不遍历多个无关应用商店，只尝试本机品牌对应商店。
- 若后端未返回该品牌商店配置，或商店拉起失败，则直接进入 APK 下载链路。
- APK 下载链路在应用内完成，并负责拉起安装器。
- 未知来源安装权限需要显式检查、引导和恢复流程。

## 4. 整体架构

整体拆分为两部分：

### 4.1 server

提供 `GET /app/update` 接口，输入当前设备上下文，返回更新策略：

- 当前版本
- 最新版本
- 最低支持版本
- 是否有更新
- 是否强更
- 更新标题与更新说明
- 平台级兜底地址
- Android / HarmonyOS 的 APK 下载地址
- iOS / Android / HarmonyOS 对应的商店配置

### 4.2 client/playground_app

新增“应用更新系统”演示页，并拆成四层：

- `entities`
  负责更新响应、商店配置、平台上下文等数据结构
- `network/repositories`
  负责请求后端接口并转换模型
- `services`
  负责版本比较、更新判定、商店命中、APK 兜底策略
- `page/widgets`
  负责演示页、更新弹窗、下载进度与失败态展示

另外需要一层平台桥接：

- Dart 层定义统一 `PlatformUpdateBridge`
- Android 通过 `MethodChannel` 实现品牌识别、商店拉起、APK 下载、安装权限检查和安装器拉起
- iOS 在补齐平台工程后通过 `MethodChannel` 或 `url_launcher` 拉起 `App Store`

## 5. 数据流

### 5.1 检查更新

1. 演示页加载后显示本地版本、平台和品牌信息
2. 用户点击“检查更新”
3. 客户端采集：
   - `platform`
   - `brand`
   - `currentVersion`
   - `buildNumber`
4. 客户端请求 `GET /app/update`
5. 服务端返回更新策略
6. 客户端根据版本比较和后端策略进入：
   - 无更新
   - 软更新
   - 强制更新

### 5.2 执行更新

- iOS：
  - 直接拉起 `App Store`
- Android：
  - 读取本机品牌
  - 仅查找该品牌对应商店配置
  - 若存在则尝试拉起商店
  - 若配置不存在或拉起失败，则开始 APK 下载
- HarmonyOS：
  - 优先使用华为应用市场
  - 若配置不存在或拉起失败，则开始 APK 下载

### 5.3 APK 下载与安装

1. 客户端请求 Android 原生层下载 APK
2. 原生层使用系统下载能力将 APK 保存到应用可访问目录
3. 下载完成后检查未知来源安装权限
4. 若无权限，弹引导并跳到系统设置页
5. 用户授权返回后重新尝试安装
6. 原生层拉起系统安装器

## 6. 接口设计

### 6.1 请求参数

`GET /app/update`

查询参数：

- `platform`: `ios | android | harmonyos`
- `brand`: `apple | xiaomi | huawei | oppo | vivo | other`
- `currentVersion`: 例如 `1.0.0`
- `buildNumber`: 例如 `1`

### 6.2 响应结构

```json
{
  "appName": "Flash IM Playground",
  "currentVersion": "1.0.0",
  "latestVersion": "1.2.0",
  "minimumSupportedVersion": "1.1.0",
  "hasUpdate": true,
  "forceUpdate": false,
  "title": "发现新版本",
  "releaseNotes": [
    "新增更新系统演示页",
    "支持品牌商店优先更新",
    "支持 APK 应用内下载与安装"
  ],
  "publishedAt": "2026-03-24T09:00:00+08:00",
  "fallbackUrl": "https://download.flashim.example.com/playground",
  "apkUrl": "https://download.flashim.example.com/playground/flash-im-playground.apk",
  "stores": {
    "ios": {
      "appStore": {
        "name": "App Store",
        "url": "https://apps.apple.com/app/id1234567890"
      }
    },
    "android": {
      "xiaomi": {
        "name": "小米应用商店",
        "url": "mimarket://details?id=com.hygx.flash_im_playground"
      },
      "huawei": {
        "name": "华为应用市场",
        "url": "appmarket://details?id=com.hygx.flash_im_playground"
      },
      "oppo": {
        "name": "OPPO 软件商店",
        "url": "oppomarket://details?packagename=com.hygx.flash_im_playground"
      },
      "vivo": {
        "name": "vivo 应用商店",
        "url": "vivomarket://details?id=com.hygx.flash_im_playground"
      }
    },
    "harmonyos": {
      "huawei": {
        "name": "华为应用市场",
        "url": "appmarket://details?id=com.hygx.flash_im_playground"
      }
    }
  }
}
```

说明：

- Android / HarmonyOS 不返回排序字段。
- 客户端只读取本机品牌命中的节点。
- 没有命中节点时直接走 `apkUrl`。

## 7. 客户端状态机

演示页建议使用显式状态模型：

- `idle`
- `checking`
- `upToDate`
- `optionalUpdate`
- `requiredUpdate`
- `storeLaunching`
- `downloading`
- `downloadFailed`
- `awaitingInstallPermission`
- `readyToInstall`
- `installLaunching`

状态切换规则：

- 接口成功且 `hasUpdate = false` 时进入 `upToDate`
- 接口成功且 `forceUpdate = false` 时进入 `optionalUpdate`
- 接口成功且 `forceUpdate = true` 时进入 `requiredUpdate`
- 点击“立即更新”后：
  - 商店模式进入 `storeLaunching`
  - APK 模式进入 `downloading`
- 下载失败进入 `downloadFailed`
- 缺少安装权限进入 `awaitingInstallPermission`
- 准备安装进入 `readyToInstall`
- 拉起安装器时进入 `installLaunching`

## 8. 平台执行规则

### 8.1 iOS

- 读取 `stores.ios.appStore`
- 有链接则拉起 `App Store`
- 无链接则回退 `fallbackUrl`

### 8.2 Android

- 客户端读取本机品牌
- 仅查找对应品牌节点：
  - 小米 -> `stores.android.xiaomi`
  - 华为 -> `stores.android.huawei`
  - OPPO -> `stores.android.oppo`
  - vivo -> `stores.android.vivo`
- 若存在则尝试拉起
- 若不存在或拉起失败，直接进入 APK 下载

### 8.3 HarmonyOS

- 只查找 `stores.harmonyos.huawei`
- 若不存在或拉起失败，直接进入 APK 下载

## 9. 失败与恢复策略

- 更新接口失败：展示失败态和重试按钮
- 版本字段不合法：按接口错误处理
- 商店链接缺失：直接回退 APK 下载或 `fallbackUrl`
- 商店拉起失败：不重试其他品牌商店，直接回退 APK 下载
- APK 下载失败：展示失败原因并允许重试
- 安装权限不足：引导去系统设置，返回后恢复安装动作
- 安装器拉起失败：提示用户从下载目录手动安装
- 强更场景失败：停留在更新页，不允许进入其他业务页面

## 10. 模块建议

建议在 `client/playground_app/lib/scenes/app_update/` 下新建模块：

- `entities/`
  - `update_info.dart`
  - `update_store_config.dart`
  - `update_device_context.dart`
- `network/`
  - `app_update_api.dart`
- `repositories/`
  - `app_update_repository.dart`
- `services/`
  - `version_comparator.dart`
  - `update_resolution_service.dart`
  - `platform_update_bridge.dart`
- `controller/`
  - `app_update_controller.dart`
  - `app_update_view_state.dart`
- `page/`
  - `app_update_page.dart`
- `widgets/`
  - `app_update_status_card.dart`
  - `app_update_dialog.dart`
  - `download_progress_panel.dart`

服务端建议在 `server/src/update/` 下拆模块，避免 `app.rs` 持续膨胀：

- `models.rs`
- `service.rs`
- `mod.rs`

## 11. 测试策略

### 11.1 server

- 新增 `server/tests/update_api.rs`
- 覆盖：
  - iOS 请求返回 `App Store`
  - Android 小米请求返回小米商店与 `apkUrl`
  - HarmonyOS 请求返回华为应用市场与 `apkUrl`
  - 低于最低支持版本时返回强更

### 11.2 Flutter 单元测试

- 版本比较逻辑
- 平台与品牌命中规则
- 商店缺失时回退 APK 下载
- 强更与软更判定
- 更新接口解析与异常处理

### 11.3 Flutter Widget 测试

- 演示页展示“检查更新”入口
- 软更弹窗包含“稍后再说”和“立即更新”
- 强更弹窗不允许关闭
- 下载态展示进度
- 失败态展示重试

### 11.4 手工验证

- Android 真机：
  - 小米 / 华为 / OPPO / vivo 任一品牌设备
  - 对应品牌商店跳转
  - 无商店配置时 APK 下载与安装
  - 未知来源安装权限引导
- iOS 真机：
  - 补齐 iOS 工程后验证 `App Store` 跳转

## 12. 实施建议

- 先完成 `server` 接口与测试，锁定契约
- 再完成 Dart 层模型与决策测试
- 再做页面状态机与 widget test
- 最后补 Android 原生桥接和 iOS 平台工程

这样可以让大部分规则先在可测试的纯 Dart 层稳定下来，再把风险集中到平台桥接实现中。
