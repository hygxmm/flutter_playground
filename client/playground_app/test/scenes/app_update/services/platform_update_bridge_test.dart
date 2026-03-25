import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:flash_im_playground/scenes/app_update/entities/update_device_context.dart';
import 'package:flash_im_playground/scenes/app_update/services/platform_update_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flash_im_playground/app_update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('商店拉起失败时返回 false 供上层回退 apk 下载', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'launchStore') {
        return false;
      }

      return null;
    });

    final bridge = MethodChannelPlatformUpdateBridge(
      channel: channel,
      packageInfo: PackageInfo(
        appName: 'Flash IM Playground',
        packageName: 'com.hygx.flash_im_playground',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
        installerStore: null,
      ),
    );

    final result = await bridge.launchStore(
      'mimarket://details?id=com.hygx.flash_im_playground',
    );

    expect(result, false);
  });

  test('设备信息会把 HarmonyOS 映射成 harmonyos 平台', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getDeviceInfo') {
        return <String, dynamic>{'brand': 'huawei', 'isHarmonyOs': true};
      }

      return null;
    });

    final bridge = MethodChannelPlatformUpdateBridge(
      channel: channel,
      packageInfo: PackageInfo(
        appName: 'Flash IM Playground',
        packageName: 'com.hygx.flash_im_playground',
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
        installerStore: null,
      ),
    );

    final context = await bridge.getDeviceContext();

    expect(context.platform, UpdatePlatform.harmonyos);
    expect(context.brand, DeviceBrand.huawei);
    expect(context.currentVersion, '1.0.0');
  });
}
