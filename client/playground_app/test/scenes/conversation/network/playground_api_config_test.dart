import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/conversation/network/playground_api_config.dart';

void main() {
  test('PlaygroundApiConfig 在未提供环境地址时回退到局域网服务地址', () {
    final config = PlaygroundApiConfig.runtime(environmentBaseUrl: '');

    expect(config.baseUrl, PlaygroundApiConfig.defaultBaseUrl);
  });

  test('PlaygroundApiConfig 优先使用环境传入的基础地址', () {
    final config = PlaygroundApiConfig.runtime(
      environmentBaseUrl: 'http://192.168.1.10:3001',
    );

    expect(config.baseUrl, 'http://192.168.1.10:3001');
  });
}
