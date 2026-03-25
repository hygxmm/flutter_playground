import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_login_session.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/page/auth_page.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';

void main() {
  testWidgets('认证页验证码登录后若要求设密则先展示设密视图，完成后再展示资料', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: _profile(hasPassword: false),
      smsLoginSession: _session(
        profile: _profile(hasPassword: false),
        mustSetPassword: true,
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

    expect(find.text('设置登录密码'), findsOneWidget);
    expect(find.text('完成后才进入正式登录态。'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('auth-set-password-field')),
      'Abc12345',
    );
    await tester.enterText(
      find.byKey(const Key('auth-set-password-confirm-field')),
      'Abc12345',
    );
    await tester.tap(find.text('保存密码并继续'));
    await tester.pumpAndSettle();

    expect(find.text('当前登录用户'), findsOneWidget);
    expect(find.text('user-7'), findsOneWidget);
    expect(repository.lastSetPassword, 'Abc12345');
  });

  testWidgets('认证页切换到密码登录后可直接进入资料视图', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: _profile(
        userId: 'user-9',
        phone: '13800138009',
        hasPassword: true,
      ),
      passwordLoginSession: _session(
        profile: _profile(
          userId: 'user-9',
          phone: '13800138009',
          hasPassword: true,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '密码登录'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-phone-field')),
      '13800138009',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'Abc12345',
    );
    await tester.tap(find.text('密码登录并继续'));
    await tester.pumpAndSettle();

    expect(find.text('当前登录用户'), findsOneWidget);
    expect(find.text('user-9'), findsOneWidget);
    expect(repository.lastPasswordLoginPassword, 'Abc12345');
  });

  testWidgets('认证页初始化已有会话但未设密码时直接展示设密视图', (tester) async {
    final repository = _PageFakeAuthRepository(
      hasSessionValue: true,
      profile: _profile(
        userId: 'user-8',
        phone: '13800138008',
        hasPassword: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('设置登录密码'), findsOneWidget);
    expect(find.text('13800138008'), findsWidgets);
  });

  testWidgets('认证页输入非法手机号发送验证码后展示错误', (tester) async {
    final repository = _PageFakeAuthRepository(
      profile: _profile(hasPassword: true),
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
    this.smsLoginSession,
    this.passwordLoginSession,
    this.hasSessionValue = false,
  });

  AuthUserProfile profile;
  final AuthLoginSession? smsLoginSession;
  final AuthLoginSession? passwordLoginSession;
  final bool hasSessionValue;
  int logoutCallCount = 0;
  int sendSmsCodeCallCount = 0;
  String? lastPasswordLoginPassword;
  String? lastSetPassword;

  @override
  Future<AuthUserProfile> fetchProfile() async => profile;

  @override
  Future<bool> hasSession() async => hasSessionValue;

  @override
  Future<AuthLoginSession> loginWithPassword(
    String phone,
    String password,
  ) async {
    lastPasswordLoginPassword = password;
    return passwordLoginSession ??
        AuthLoginSession(profile: profile, mustSetPassword: false);
  }

  @override
  Future<AuthLoginSession> loginWithSms(String phone, String code) async {
    return smsLoginSession ??
        AuthLoginSession(profile: profile, mustSetPassword: false);
  }

  @override
  Future<void> logout() async {
    logoutCallCount += 1;
  }

  @override
  Future<String> sendSmsCode(String phone) async {
    sendSmsCodeCallCount += 1;
    return '654321';
  }

  @override
  Future<void> setPassword(String password) async {
    lastSetPassword = password;
    profile = profile.copyWith(hasPassword: true);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}

AuthUserProfile _profile({
  String userId = 'user-7',
  String phone = '13800138000',
  bool hasPassword = true,
}) {
  return AuthUserProfile(
    userId: userId,
    nickname: phone,
    avatar: 'https://static.flashim.example.com/avatar/default.png',
    phone: phone,
    hasPassword: hasPassword,
  );
}

AuthLoginSession _session({
  required AuthUserProfile profile,
  bool mustSetPassword = false,
}) {
  return AuthLoginSession(profile: profile, mustSetPassword: mustSetPassword);
}
