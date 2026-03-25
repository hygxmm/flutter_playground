import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/page/auth_page.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';

void main() {
  testWidgets('认证页完成发送验证码和登录后展示用户资料', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: const AuthUserProfile(
        userId: 'user-7',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-phone-field')),
      '13800138000',
    );
    await tester.tap(find.text('发送验证码'));
    await tester.pump();

    expect(find.text('60 s'), findsOneWidget);
    expect(find.textContaining('654321'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('auth-code-field')), '654321');
    await tester.tap(find.text('验证并登录'));
    await tester.pumpAndSettle();

    expect(find.text('13800138000'), findsWidgets);
    expect(find.text('user-7'), findsOneWidget);
  });

  testWidgets('认证页退出登录后返回登录视图', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: const AuthUserProfile(
        userId: 'user-7',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-phone-field')),
      '13800138000',
    );
    await tester.enterText(find.byKey(const Key('auth-code-field')), '654321');
    await tester.tap(find.text('验证并登录'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();

    expect(find.text('发送验证码'), findsOneWidget);
    expect(repository.logoutCallCount, 1);
  });

  testWidgets('认证页初始化已有会话时直接展示用户资料', (tester) async {
    final repository = _PageFakeAuthRepository(
      hasSessionValue: true,
      profile: const AuthUserProfile(
        userId: 'user-8',
        nickname: '夜航',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138008',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('当前登录用户'), findsOneWidget);
    expect(find.text('夜航'), findsOneWidget);
    expect(find.text('user-8'), findsOneWidget);
  });

  testWidgets('认证页输入非法手机号发送验证码后展示错误', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: const AuthUserProfile(
        userId: 'user-7',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('auth-phone-field')), '123');
    await tester.tap(find.text('发送验证码'));
    await tester.pump();

    expect(find.text('请输入合法的 11 位手机号。'), findsOneWidget);
    expect(repository.sendSmsCodeCallCount, 0);
  });
}

class _PageFakeAuthRepository implements AuthRepositoryClient {
  _PageFakeAuthRepository({
    required this.profile,
    this.hasSessionValue = false,
  });

  final AuthUserProfile profile;
  final bool hasSessionValue;
  int logoutCallCount = 0;
  int sendSmsCodeCallCount = 0;

  @override
  Future<AuthUserProfile> fetchProfile() async => profile;

  @override
  Future<bool> hasSession() async => hasSessionValue;

  @override
  Future<AuthUserProfile> login(String phone, String code) async => profile;

  @override
  Future<void> logout() async {
    logoutCallCount += 1;
  }

  @override
  Future<String> sendSmsCode(String phone) async {
    sendSmsCodeCallCount += 1;
    return '654321';
  }
}
