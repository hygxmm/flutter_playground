# Playground App 更新系统 Implementation Plan

> **For agentic workers:** REQUIRED: Use superpowers:subagent-driven-development (if subagents available) or superpowers:executing-plans to implement this plan. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 `server/` 和 `client/playground_app/` 增加一套可演练的应用更新系统，支持 iOS `App Store` 跳转、Android/HarmonyOS 品牌商店命中，以及 APK 应用内下载和安装。

**Architecture:** 后端通过 `GET /app/update` 统一下发更新策略，客户端使用纯 Dart 决策层解析版本与渠道，再通过平台桥接执行商店跳转或 APK 下载安装。Android 商店选择由客户端根据本机品牌直接命中，不做多商店轮询；当前 `playground_app` 尚无 `ios/` 平台工程，因此 iOS 在本计划中同时包含平台工程补齐步骤。

**Tech Stack:** Rust `axum`、Flutter、Dio、MethodChannel、Android `DownloadManager` / Package Installer、Flutter widget test / Rust integration test

---

### Task 1: 锁定后端更新接口契约

**Files:**
- Create: `server/src/update/mod.rs`
- Create: `server/src/update/models.rs`
- Create: `server/src/update/service.rs`
- Create: `server/tests/update_api.rs`
- Modify: `server/src/app.rs`
- Modify: `server/src/lib.rs`

- [ ] **Step 1: 先写失败的接口测试**

```rust
#[tokio::test]
async fn get_app_update_for_xiaomi_returns_brand_store_and_apk_url() {
    let response = server::app()
        .oneshot(
            Request::builder()
                .uri("/app/update?platform=android&brand=xiaomi&currentVersion=1.0.0&buildNumber=1")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);
    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();

    assert_eq!(value["stores"]["android"]["xiaomi"]["name"], "小米应用商店");
    assert!(value["apkUrl"].as_str().unwrap().ends_with(".apk"));
}
```

- [ ] **Step 2: 运行测试，确认当前失败**

Run: `cd server && cargo test get_app_update_for_xiaomi_returns_brand_store_and_apk_url -- --exact`

Expected: FAIL，原因应为 `/app/update` 路由尚不存在。

- [ ] **Step 3: 继续补一条强更测试**

```rust
#[tokio::test]
async fn get_app_update_below_minimum_supported_version_returns_force_update() {
    let response = server::app()
        .oneshot(
            Request::builder()
                .uri("/app/update?platform=android&brand=oppo&currentVersion=0.9.0&buildNumber=1")
                .body(Body::empty())
                .unwrap(),
        )
        .await
        .unwrap();

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let value: serde_json::Value = serde_json::from_slice(&body).unwrap();

    assert_eq!(value["forceUpdate"], true);
    assert_eq!(value["minimumSupportedVersion"], "1.1.0");
}
```

- [ ] **Step 4: 运行第二条测试，确认失败**

Run: `cd server && cargo test get_app_update_below_minimum_supported_version_returns_force_update -- --exact`

Expected: FAIL，原因应为接口尚未实现。

- [ ] **Step 5: 写最小实现让测试通过**

```rust
pub fn resolve_update_response(query: UpdateQuery) -> UpdateResponse {
    let force_update = compare_versions(&query.current_version, "1.1.0").is_lt();

    UpdateResponse {
        app_name: "Flash IM Playground".into(),
        current_version: query.current_version,
        latest_version: "1.2.0".into(),
        minimum_supported_version: "1.1.0".into(),
        has_update: true,
        force_update,
        title: if force_update { "发现关键更新" } else { "发现新版本" }.into(),
        release_notes: vec![
            "新增更新系统演示页".into(),
            "支持品牌商店优先更新".into(),
            "支持 APK 应用内下载与安装".into(),
        ],
        published_at: "2026-03-24T09:00:00+08:00".into(),
        fallback_url: "https://download.flashim.example.com/playground".into(),
        apk_url: "https://download.flashim.example.com/playground/flash-im-playground.apk".into(),
        stores: build_store_config(),
    }
}
```

- [ ] **Step 6: 在路由层注册新接口**

```rust
pub fn app() -> Router {
    Router::new()
        .route("/v", get(get_version))
        .route("/conversation", get(get_conversations))
        .route("/app/update", get(get_app_update))
        .route("/ws", get(ws_handler))
}
```

- [ ] **Step 7: 运行新增更新接口测试**

Run: `cd server && cargo test update_api -- --nocapture`

Expected: PASS

- [ ] **Step 8: 运行服务端完整验证**

Run:

```bash
cd server
cargo fmt --all
cargo clippy --all-targets --all-features -- -D warnings
cargo test
```

Expected: 全部 PASS

### Task 2: 建立 playground 的更新领域模型与接口访问层

**Files:**
- Create: `client/playground_app/lib/scenes/app_update/entities/update_device_context.dart`
- Create: `client/playground_app/lib/scenes/app_update/entities/update_info.dart`
- Create: `client/playground_app/lib/scenes/app_update/entities/update_store_config.dart`
- Create: `client/playground_app/lib/scenes/app_update/network/app_update_api.dart`
- Create: `client/playground_app/lib/scenes/app_update/repositories/app_update_repository.dart`
- Create: `client/playground_app/test/scenes/app_update/network/app_update_api_test.dart`

- [ ] **Step 1: 先写 API 解析失败测试**

```dart
test('更新接口响应根节点不是 Map 时抛出 FormatException', () async {
  final dio = Dio()..httpClientAdapter = MockAdapter((server) {
    server.onGet('/app/update', (request) {
      request.reply(200, ['unexpected']);
    });
  });

  final api = AppUpdateApi(
    dio: dio,
    config: const PlaygroundApiConfig(baseUrl: 'https://example.com'),
  );

  expect(api.fetchUpdateInfo(context), throwsFormatException);
});
```

- [ ] **Step 2: 运行单测，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/app_update/network/app_update_api_test.dart`

Expected: FAIL，原因应为 `AppUpdateApi` 尚不存在。

- [ ] **Step 3: 写成功解析测试**

```dart
test('更新接口会解析版本信息、apkUrl 和 stores', () async {
  // 使用 MockAdapter 返回一份最小合法响应
  expect(result.latestVersion, '1.2.0');
  expect(result.apkUrl, endsWith('.apk'));
  expect(result.stores.android['xiaomi']?.name, '小米应用商店');
});
```

- [ ] **Step 4: 写最小实现**

```dart
class AppUpdateApi {
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context) async {
    final response = await _dio.get<dynamic>(
      '/app/update',
      queryParameters: context.toQueryParameters(),
    );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('更新接口响应根节点必须是 Map。');
    }

    return UpdateInfo.fromJson(data);
  }
}
```

- [ ] **Step 5: 运行接口访问层单测**

Run: `cd client/playground_app && flutter test test/scenes/app_update/network/app_update_api_test.dart`

Expected: PASS

### Task 3: 建立版本判定与更新决策服务

**Files:**
- Create: `client/playground_app/lib/scenes/app_update/services/version_comparator.dart`
- Create: `client/playground_app/lib/scenes/app_update/services/platform_update_bridge.dart`
- Create: `client/playground_app/lib/scenes/app_update/services/update_resolution_service.dart`
- Create: `client/playground_app/test/scenes/app_update/services/update_resolution_service_test.dart`

- [ ] **Step 1: 先写品牌命中规则测试**

```dart
test('小米设备只命中小米应用商店', () {
  final result = service.resolveAction(
    device: const UpdateDeviceContext(
      platform: UpdatePlatform.android,
      brand: DeviceBrand.xiaomi,
      currentVersion: '1.0.0',
      buildNumber: '1',
    ),
    update: updateInfo,
  );

  expect(result.mode, UpdateLaunchMode.store);
  expect(result.store?.name, '小米应用商店');
});
```

- [ ] **Step 2: 运行测试，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/app_update/services/update_resolution_service_test.dart`

Expected: FAIL，原因应为决策服务尚不存在。

- [ ] **Step 3: 补一条 APK 兜底测试**

```dart
test('当品牌商店缺失时回退到 apk 下载', () {
  final result = service.resolveAction(
    device: androidVivoContext,
    update: updateInfoWithoutVivoStore,
  );

  expect(result.mode, UpdateLaunchMode.apk);
  expect(result.apkUrl, isNotEmpty);
});
```

- [ ] **Step 4: 写最小实现**

```dart
UpdateLaunchPlan resolveAction({
  required UpdateDeviceContext device,
  required UpdateInfo update,
}) {
  final store = switch (device.platform) {
    UpdatePlatform.ios => update.stores.ios['appStore'],
    UpdatePlatform.android => update.stores.android[device.brand.key],
    UpdatePlatform.harmonyos => update.stores.harmonyos['huawei'],
  };

  if (store != null) {
    return UpdateLaunchPlan.store(store: store);
  }

  return UpdateLaunchPlan.apk(apkUrl: update.apkUrl, fallbackUrl: update.fallbackUrl);
}
```

- [ ] **Step 5: 为版本比较补测试并实现**

```dart
test('低于 minimumSupportedVersion 时判定为强更', () {
  expect(comparator.isBelow('1.0.0', '1.1.0'), true);
});
```

- [ ] **Step 6: 运行纯 Dart 决策层测试**

Run: `cd client/playground_app && flutter test test/scenes/app_update/services/update_resolution_service_test.dart`

Expected: PASS

### Task 4: 实现更新页面、弹窗与状态机

**Files:**
- Create: `client/playground_app/lib/scenes/app_update/controller/app_update_controller.dart`
- Create: `client/playground_app/lib/scenes/app_update/controller/app_update_view_state.dart`
- Create: `client/playground_app/lib/scenes/app_update/page/app_update_page.dart`
- Create: `client/playground_app/lib/scenes/app_update/widgets/app_update_dialog.dart`
- Create: `client/playground_app/lib/scenes/app_update/widgets/app_update_status_card.dart`
- Create: `client/playground_app/lib/scenes/app_update/widgets/download_progress_panel.dart`
- Modify: `client/playground_app/lib/registry/playground_registry.dart`
- Modify: `client/playground_app/test/widget_test.dart`
- Create: `client/playground_app/test/scenes/app_update/page/app_update_page_test.dart`

- [ ] **Step 1: 先写 widget 测试，验证目录里出现更新系统入口**

```dart
testWidgets('游乐场首页展示应用更新系统入口', (tester) async {
  await tester.pumpWidget(const PlaygroundApp());

  expect(find.text('应用更新系统'), findsOneWidget);
});
```

- [ ] **Step 2: 运行测试，确认失败**

Run: `cd client/playground_app && flutter test test/widget_test.dart`

Expected: FAIL，原因应为注册表中尚未增加入口。

- [ ] **Step 3: 再写软更弹窗测试**

```dart
testWidgets('软更新弹窗展示稍后再说和立即更新', (tester) async {
  await tester.pumpWidget(buildUpdatePage(optionalState));

  expect(find.text('稍后再说'), findsOneWidget);
  expect(find.text('立即更新'), findsOneWidget);
});
```

- [ ] **Step 4: 写强更弹窗测试**

```dart
testWidgets('强更弹窗不展示稍后再说', (tester) async {
  await tester.pumpWidget(buildUpdatePage(forceState));

  expect(find.text('稍后再说'), findsNothing);
  expect(find.text('立即更新'), findsOneWidget);
});
```

- [ ] **Step 5: 写最小页面与状态实现**

```dart
sealed class AppUpdateViewState {
  const AppUpdateViewState();
}

final class AppUpdateOptionalState extends AppUpdateViewState {
  const AppUpdateOptionalState({required this.info});
  final UpdateInfo info;
}
```

- [ ] **Step 6: 把页面注册到游乐场目录**

```dart
PlaygroundEntry(
  title: '应用更新系统',
  description: '演练版本检查、品牌商店跳转、APK 下载与安装。',
  builder: (context) => AppUpdatePage(controller: AppUpdateController(...)),
),
```

- [ ] **Step 7: 运行页面相关测试**

Run:

```bash
cd client/playground_app
flutter test test/widget_test.dart
flutter test test/scenes/app_update/page/app_update_page_test.dart
```

Expected: PASS

### Task 5: 实现 Android 原生桥接与 APK 下载安装链路

**Files:**
- Modify: `client/playground_app/pubspec.yaml`
- Modify: `client/playground_app/android/app/src/main/AndroidManifest.xml`
- Modify: `client/playground_app/android/app/src/main/kotlin/com/hygx/flash_im_playground/MainActivity.kt`
- Create: `client/playground_app/android/app/src/main/res/xml/file_paths.xml`
- Create: `client/playground_app/test/scenes/app_update/services/platform_update_bridge_test.dart`

- [ ] **Step 1: 先写 Dart 侧桥接测试**

```dart
test('商店拉起失败时返回 false 供上层回退 apk 下载', () async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (_) async => false);

  expect(await bridge.launchStore('mimarket://details?id=test'), false);
});
```

- [ ] **Step 2: 运行测试，确认失败**

Run: `cd client/playground_app && flutter test test/scenes/app_update/services/platform_update_bridge_test.dart`

Expected: FAIL，原因应为桥接实现尚不存在。

- [ ] **Step 3: 在 AndroidManifest 中声明安装与文件共享能力**

```xml
<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />

<provider
    android:name="androidx.core.content.FileProvider"
    android:authorities="${applicationId}.fileprovider"
    android:exported="false"
    android:grantUriPermissions="true">
    <meta-data
        android:name="android.support.FILE_PROVIDER_PATHS"
        android:resource="@xml/file_paths" />
</provider>
```

- [ ] **Step 4: 在 MainActivity 中注册 MethodChannel**

```kotlin
MethodChannel(
    flutterEngine.dartExecutor.binaryMessenger,
    "flash_im_playground/app_update"
).setMethodCallHandler { call, result ->
    when (call.method) {
        "getDeviceBrand" -> result.success(Build.BRAND.lowercase())
        "launchStore" -> result.success(launchStore(call.argument("url")))
        "downloadApk" -> downloadApk(call, result)
        "canInstallApk" -> result.success(packageManager.canRequestPackageInstalls())
        "openInstallSettings" -> result.success(openInstallSettings())
        "installApk" -> result.success(installApk(call.argument("path")))
        else -> result.notImplemented()
    }
}
```

- [ ] **Step 5: 使用 DownloadManager 实现 APK 下载**

```kotlin
val request = DownloadManager.Request(Uri.parse(url))
    .setNotificationVisibility(
        DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED
    )
    .setDestinationInExternalFilesDir(this, Environment.DIRECTORY_DOWNLOADS, fileName)
```

- [ ] **Step 6: 用 FileProvider + ACTION_VIEW 拉起安装器**

```kotlin
val apkUri = FileProvider.getUriForFile(this, "$packageName.fileprovider", apkFile)
val intent = Intent(Intent.ACTION_VIEW)
    .setDataAndType(apkUri, "application/vnd.android.package-archive")
    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
startActivity(intent)
```

- [ ] **Step 7: 运行 Flutter 测试与 Android 构建检查**

Run:

```bash
cd client/playground_app
flutter test test/scenes/app_update/services/platform_update_bridge_test.dart
flutter analyze
flutter build apk --debug
```

Expected: PASS

### Task 6: 补齐 iOS 平台工程并接入 App Store 跳转

**Files:**
- Create: `client/playground_app/ios/Runner/Info.plist`
- Create: `client/playground_app/ios/Runner/AppDelegate.swift`
- Create: `client/playground_app/ios/Runner.xcodeproj/project.pbxproj`
- Modify: `client/playground_app/pubspec.yaml`
- Modify: `client/playground_app/lib/scenes/app_update/services/platform_update_bridge.dart`

- [ ] **Step 1: 先生成 iOS 平台工程**

Run: `cd client/playground_app && flutter create --platforms=ios .`

Expected: 生成 `ios/` 目录且不改写现有 `lib/` 与 `test/` 逻辑。

- [ ] **Step 2: 写一个桥接层测试，确保 iOS 走 App Store URL**

```dart
test('iOS 更新会优先拉起 App Store', () async {
  expect(await bridge.launchStore('https://apps.apple.com/app/id1234567890'), true);
});
```

- [ ] **Step 3: 用最小实现接入 iOS 跳转**

```dart
Future<bool> launchStore(String url) async {
  return _channel.invokeMethod<bool>('launchStore', {'url': url}) ?? false;
}
```

- [ ] **Step 4: 在 iOS 原生层打开 App Store**

```swift
if let url = URL(string: urlString) {
    UIApplication.shared.open(url, options: [:]) { success in
        result(success)
    }
}
```

- [ ] **Step 5: 运行 Flutter 测试并做 iOS 构建校验**

Run:

```bash
cd client/playground_app
flutter test
flutter build ios --simulator
```

Expected: PASS

### Task 7: 做端到端回归与文档更新

**Files:**
- Modify: `docs/develop/client-playground.md`
- Modify: `docs/develop/playground-app-update-system.md`

- [ ] **Step 1: 更新 playground 开发文档**

```md
- 新增“应用更新系统”演示页
- Android 只命中本机品牌商店
- 无品牌商店配置时回退 APK 下载
- iOS 需要 `ios/` 平台工程后才能做真机验证
```

- [ ] **Step 2: 执行最终验证**

Run:

```bash
cd server && cargo test
cd ../client/playground_app && flutter test
```

Expected: PASS

- [ ] **Step 3: 做 Android 真机冒烟验证**

Run:

```bash
cd client/playground_app
flutter run -d <android-device-id>
```

Expected:

- [ ] 小米 / 华为 / OPPO / vivo 设备能命中对应商店
- [ ] 无商店配置时进入 APK 下载
- [ ] 下载完成后能引导安装权限并拉起安装器

- [ ] **Step 4: 记录验证结果并准备提交**

```bash
git status
git add server client/playground_app docs/develop discuss tasks/lessons.md
git commit -m "设计并规划 playground 应用更新系统"
```
