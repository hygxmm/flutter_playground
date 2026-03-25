import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/app_update/entities/update_device_context.dart';
import 'package:flash_im_playground/scenes/app_update/entities/update_info.dart';
import 'package:flash_im_playground/scenes/app_update/entities/update_store_config.dart';
import 'package:flash_im_playground/scenes/app_update/services/update_resolution_service.dart';
import 'package:flash_im_playground/scenes/app_update/services/version_comparator.dart';

void main() {
  final service = UpdateResolutionService(
    comparator: const VersionComparator(),
  );

  test('小米设备只命中小米应用商店', () {
    final result = service.resolveAction(
      device: const UpdateDeviceContext(
        platform: UpdatePlatform.android,
        brand: DeviceBrand.xiaomi,
        currentVersion: '1.0.0',
        buildNumber: '1',
      ),
      update: _buildUpdateInfo(),
    );

    expect(result.mode, UpdateLaunchMode.store);
    expect(result.store?.name, '小米应用商店');
  });

  test('当品牌商店缺失时回退到 apk 下载', () {
    final result = service.resolveAction(
      device: const UpdateDeviceContext(
        platform: UpdatePlatform.android,
        brand: DeviceBrand.vivo,
        currentVersion: '1.0.0',
        buildNumber: '1',
      ),
      update: _buildUpdateInfo(
        android: <String, UpdateStoreLink>{
          'xiaomi': const UpdateStoreLink(
            name: '小米应用商店',
            url: 'mimarket://details?id=com.hygx.flash_im_playground',
          ),
        },
      ),
    );

    expect(result.mode, UpdateLaunchMode.apk);
    expect(
      result.apkUrl,
      'https://download.flashim.example.com/playground/flash-im-playground.apk',
    );
  });

  test('低于 minimumSupportedVersion 时判定为强更', () {
    final decision = service.resolveAvailability(
      currentVersion: '1.0.0',
      update: _buildUpdateInfo(minimumSupportedVersion: '1.1.0'),
    );

    expect(decision, UpdateAvailability.required);
  });
}

UpdateInfo _buildUpdateInfo({
  String minimumSupportedVersion = '1.1.0',
  Map<String, UpdateStoreLink>? android,
}) {
  return UpdateInfo(
    appName: 'Flash IM Playground',
    currentVersion: '1.0.0',
    latestVersion: '1.2.0',
    minimumSupportedVersion: minimumSupportedVersion,
    hasUpdate: true,
    forceUpdate: false,
    title: '发现新版本',
    releaseNotes: const ['新增更新系统演示页'],
    publishedAt: '2026-03-24T09:00:00+08:00',
    fallbackUrl: 'https://download.flashim.example.com/playground',
    apkUrl:
        'https://download.flashim.example.com/playground/flash-im-playground.apk',
    stores: UpdateStoreCollection(
      ios: const <String, UpdateStoreLink>{
        'appStore': UpdateStoreLink(
          name: 'App Store',
          url: 'https://apps.apple.com/app/id1234567890',
        ),
      },
      android:
          android ??
          const <String, UpdateStoreLink>{
            'xiaomi': UpdateStoreLink(
              name: '小米应用商店',
              url: 'mimarket://details?id=com.hygx.flash_im_playground',
            ),
            'huawei': UpdateStoreLink(
              name: '华为应用市场',
              url: 'appmarket://details?id=com.hygx.flash_im_playground',
            ),
          },
      harmonyos: const <String, UpdateStoreLink>{
        'huawei': UpdateStoreLink(
          name: '华为应用市场',
          url: 'appmarket://details?id=com.hygx.flash_im_playground',
        ),
      },
    ),
  );
}
