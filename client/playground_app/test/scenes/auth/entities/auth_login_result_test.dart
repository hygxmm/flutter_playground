import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_login_result.dart';

void main() {
  test('AuthLoginResult 能从接口 JSON 解析登录结果', () {
    final result = AuthLoginResult.fromJson(<String, dynamic>{
      'token': 'jwt-token',
      'user_id': 'user-7',
    });

    expect(result.token, 'jwt-token');
    expect(result.userId, 'user-7');
  });

  test('AuthLoginResult 在缺少字段时回退为空字符串', () {
    final result = AuthLoginResult.fromJson(<String, dynamic>{});

    expect(result.token, isEmpty);
    expect(result.userId, isEmpty);
  });
}
