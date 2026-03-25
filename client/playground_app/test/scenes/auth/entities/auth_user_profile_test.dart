import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';

void main() {
  test('AuthUserProfile 能从接口 JSON 解析用户资料', () {
    final profile = AuthUserProfile.fromJson(<String, dynamic>{
      'user_id': 'user-7',
      'nickname': '夜航',
      'avatar': 'https://static.flashim.example.com/avatar/default.png',
      'phone': '13800138000',
      'has_password': true,
    });

    expect(profile.userId, 'user-7');
    expect(profile.nickname, '夜航');
    expect(
      profile.avatar,
      'https://static.flashim.example.com/avatar/default.png',
    );
    expect(profile.phone, '13800138000');
    expect(profile.hasPassword, isTrue);
  });

  test('AuthUserProfile 在缺少字段时回退为空字符串', () {
    final profile = AuthUserProfile.fromJson(<String, dynamic>{});

    expect(profile.userId, isEmpty);
    expect(profile.nickname, isEmpty);
    expect(profile.avatar, isEmpty);
    expect(profile.phone, isEmpty);
    expect(profile.hasPassword, isFalse);
  });
}
