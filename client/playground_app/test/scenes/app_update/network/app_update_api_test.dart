import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'package:flash_im_playground/scenes/app_update/entities/update_device_context.dart';
import 'package:flash_im_playground/scenes/app_update/network/app_update_api.dart';
import 'package:flash_im_playground/scenes/conversation/network/playground_api_config.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;

  const context = UpdateDeviceContext(
    platform: UpdatePlatform.android,
    brand: DeviceBrand.xiaomi,
    currentVersion: '1.0.0',
    buildNumber: '1',
  );

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:3001'));
    adapter = DioAdapter(dio: dio);
  });

  test('更新接口会解析版本信息、apkUrl 和 stores', () async {
    adapter.onGet(
      '/app/update',
      (server) => server.reply(200, <String, dynamic>{
        'appName': 'Flash IM Playground',
        'currentVersion': '1.0.0',
        'latestVersion': '1.2.0',
        'minimumSupportedVersion': '1.1.0',
        'hasUpdate': true,
        'forceUpdate': false,
        'title': '发现新版本',
        'releaseNotes': ['新增更新系统演示页'],
        'publishedAt': '2026-03-24T09:00:00+08:00',
        'fallbackUrl': 'https://download.flashim.example.com/playground',
        'apkUrl':
            'https://download.flashim.example.com/playground/flash-im-playground.apk',
        'stores': <String, dynamic>{
          'ios': <String, dynamic>{
            'appStore': <String, dynamic>{
              'name': 'App Store',
              'url': 'https://apps.apple.com/app/id1234567890',
            },
          },
          'android': <String, dynamic>{
            'xiaomi': <String, dynamic>{
              'name': '小米应用商店',
              'url': 'mimarket://details?id=com.hygx.flash_im_playground',
            },
          },
          'harmonyos': <String, dynamic>{
            'huawei': <String, dynamic>{
              'name': '华为应用市场',
              'url': 'appmarket://details?id=com.hygx.flash_im_playground',
            },
          },
        },
      }),
      queryParameters: context.toQueryParameters(),
    );

    final api = AppUpdateApi(
      dio: dio,
      config: const PlaygroundApiConfig(baseUrl: 'https://example.com'),
    );

    final result = await api.fetchUpdateInfo(context);

    expect(result.latestVersion, '1.2.0');
    expect(
      result.apkUrl,
      'https://download.flashim.example.com/playground/flash-im-playground.apk',
    );
    expect(result.stores.android['xiaomi']?.name, '小米应用商店');
  });

  test('更新接口响应根节点不是 Map 时抛出 FormatException', () async {
    adapter.onGet(
      '/app/update',
      (server) => server.reply(200, ['unexpected']),
      queryParameters: context.toQueryParameters(),
    );

    final api = AppUpdateApi(
      dio: dio,
      config: const PlaygroundApiConfig(baseUrl: 'https://example.com'),
    );

    await expectLater(
      api.fetchUpdateInfo(context),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('Map'),
        ),
      ),
    );
  });
}
