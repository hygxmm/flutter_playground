import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/app_update/entities/update_device_context.dart';
import 'package:flash_im_playground/scenes/app_update/entities/update_info.dart';
import 'package:flash_im_playground/scenes/app_update/entities/update_store_config.dart';
import 'package:flash_im_playground/scenes/app_update/page/app_update_page.dart';
import 'package:flash_im_playground/scenes/app_update/repositories/app_update_repository.dart';
import 'package:flash_im_playground/scenes/app_update/services/platform_update_bridge.dart';
import 'package:flash_im_playground/scenes/app_update/services/update_resolution_service.dart';
import 'package:flash_im_playground/scenes/app_update/services/version_comparator.dart';

void main() {
  testWidgets('应用更新页软更时展示稍后再说和立即更新', (tester) async {
    final repository = _FakeAppUpdateRepository(
      updateInfo: _buildUpdateInfo(forceUpdate: false),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppUpdatePage(
          repository: repository,
          bridge: const _FakePlatformUpdateBridge(),
          resolutionService: const UpdateResolutionService(
            comparator: VersionComparator(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();

    expect(find.text('稍后再说'), findsOneWidget);
    expect(find.text('立即更新'), findsOneWidget);
  });

  testWidgets('应用更新页强更时不展示稍后再说', (tester) async {
    final repository = _FakeAppUpdateRepository(
      updateInfo: _buildUpdateInfo(forceUpdate: true),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppUpdatePage(
          repository: repository,
          bridge: const _FakePlatformUpdateBridge(),
          resolutionService: const UpdateResolutionService(
            comparator: VersionComparator(),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('检查更新'));
    await tester.pumpAndSettle();

    expect(find.text('稍后再说'), findsNothing);
    expect(find.text('立即更新'), findsOneWidget);
  });
}

class _FakeAppUpdateRepository implements AppUpdateRepositoryClient {
  _FakeAppUpdateRepository({required this.updateInfo});

  final UpdateInfo updateInfo;

  @override
  Future<UpdateInfo> fetchUpdateInfo(UpdateDeviceContext context) async {
    return updateInfo.copyWith(currentVersion: context.currentVersion);
  }
}

class _FakePlatformUpdateBridge implements PlatformUpdateBridge {
  const _FakePlatformUpdateBridge();

  @override
  Future<bool> canInstallApk() async => true;

  @override
  Future<DownloadedApk> downloadApk(String url) async {
    return const DownloadedApk(
      path: '/tmp/flash-im-playground.apk',
      fileName: 'flash-im-playground.apk',
    );
  }

  @override
  Future<UpdateDeviceContext> getDeviceContext() async {
    return const UpdateDeviceContext(
      platform: UpdatePlatform.android,
      brand: DeviceBrand.xiaomi,
      currentVersion: '1.0.0',
      buildNumber: '1',
    );
  }

  @override
  Future<bool> installApk(String path) async => true;

  @override
  Future<bool> launchExternalUrl(String url) async => true;

  @override
  Future<bool> launchStore(String url) async => true;

  @override
  Future<bool> openInstallSettings() async => true;
}

UpdateInfo _buildUpdateInfo({required bool forceUpdate}) {
  return UpdateInfo(
    appName: 'Flash IM Playground',
    currentVersion: '1.0.0',
    latestVersion: '1.2.0',
    minimumSupportedVersion: forceUpdate ? '1.0.0' : '0.9.0',
    hasUpdate: true,
    forceUpdate: forceUpdate,
    title: forceUpdate ? '发现关键更新' : '发现新版本',
    releaseNotes: const ['新增更新系统演示页'],
    publishedAt: '2026-03-24T09:00:00+08:00',
    fallbackUrl: 'https://download.flashim.example.com/playground',
    apkUrl:
        'https://download.flashim.example.com/playground/flash-im-playground.apk',
    stores: const UpdateStoreCollection(
      ios: <String, UpdateStoreLink>{
        'appStore': UpdateStoreLink(
          name: 'App Store',
          url: 'https://apps.apple.com/app/id1234567890',
        ),
      },
      android: <String, UpdateStoreLink>{
        'xiaomi': UpdateStoreLink(
          name: '小米应用商店',
          url: 'mimarket://details?id=com.hygx.flash_im_playground',
        ),
      },
      harmonyos: <String, UpdateStoreLink>{
        'huawei': UpdateStoreLink(
          name: '华为应用市场',
          url: 'appmarket://details?id=com.hygx.flash_im_playground',
        ),
      },
    ),
  );
}
