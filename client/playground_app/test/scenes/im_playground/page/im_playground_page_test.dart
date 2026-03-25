import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_login_session.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';
import 'package:flash_im_playground/scenes/chat_room/repositories/chat_room_repository.dart';
import 'package:flash_im_playground/scenes/im_playground/page/im_playground_page.dart';

void main() {
  testWidgets('ImPlaygroundPage 验证码登录要求设密时先展示设密页，完成后进入主壳层', (tester) async {
    final authRepository = _FakeAuthRepository(
      profile: _profile(
        userId: 'user-9',
        phone: '13800138009',
        hasPassword: false,
      ),
      smsLoginSession: _session(
        profile: _profile(
          userId: 'user-9',
          phone: '13800138009',
          hasPassword: false,
        ),
        mustSetPassword: true,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ImPlaygroundPage(
          authRepository: authRepository,
          chatRoomRepository: _FakeChatRoomRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('手机号登录'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('im-login-phone-field')),
      '13800138009',
    );
    await tester.enterText(
      find.byKey(const Key('im-login-code-field')),
      '654321',
    );
    await tester.tap(find.text('验证并登录'));
    await tester.pumpAndSettle();

    expect(find.text('设置登录密码'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('im-set-password-field')),
      'Abc12345',
    );
    await tester.enterText(
      find.byKey(const Key('im-set-password-confirm-field')),
      'Abc12345',
    );
    await tester.tap(find.text('保存密码并进入 IM'));
    await tester.pumpAndSettle();

    expect(find.text('聊天室'), findsWidgets);
    expect(find.text('我的'), findsOneWidget);
    expect(authRepository.lastSetPassword, 'Abc12345');
  });

  testWidgets('ImPlaygroundPage 切换到密码登录后可直接进入主壳层', (tester) async {
    final authRepository = _FakeAuthRepository(
      profile: _profile(
        userId: 'user-10',
        phone: '13800138010',
        hasPassword: true,
      ),
      passwordLoginSession: _session(
        profile: _profile(
          userId: 'user-10',
          phone: '13800138010',
          hasPassword: true,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ImPlaygroundPage(
          authRepository: authRepository,
          chatRoomRepository: _FakeChatRoomRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('密码登录'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('im-login-phone-field')),
      '13800138010',
    );
    await tester.enterText(
      find.byKey(const Key('im-login-password-field')),
      'Abc12345',
    );
    await tester.tap(find.text('密码登录并进入 IM'));
    await tester.pumpAndSettle();

    expect(find.text('聊天室'), findsWidgets);
    expect(find.text('手机号登录'), findsNothing);
    expect(authRepository.lastPasswordLoginPassword, 'Abc12345');
  });

  testWidgets('ImPlaygroundPage 退出登录后回到登录页', (tester) async {
    final authRepository = _FakeAuthRepository(
      profile: _profile(
        userId: 'user-11',
        phone: '13800138011',
        hasPassword: true,
      ),
      smsLoginSession: _session(
        profile: _profile(
          userId: 'user-11',
          phone: '13800138011',
          hasPassword: true,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ImPlaygroundPage(
          authRepository: authRepository,
          chatRoomRepository: _FakeChatRoomRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('im-login-phone-field')),
      '13800138011',
    );
    await tester.enterText(
      find.byKey(const Key('im-login-code-field')),
      '654321',
    );
    await tester.tap(find.text('验证并登录'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('退出登录'));
    await tester.pumpAndSettle();

    expect(find.text('手机号登录'), findsOneWidget);
    expect(authRepository.logoutCallCount, 1);
  });

  testWidgets('ImPlaygroundPage 已有会话但未设密码时直接进入设密页', (tester) async {
    final authRepository = _FakeAuthRepository(
      hasSessionValue: true,
      profile: _profile(
        userId: 'user-12',
        phone: '13800138012',
        hasPassword: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ImPlaygroundPage(
          authRepository: authRepository,
          chatRoomRepository: _FakeChatRoomRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('设置登录密码'), findsOneWidget);
    expect(find.text('13800138012'), findsWidgets);
  });
}

class _FakeAuthRepository implements AuthRepositoryClient {
  _FakeAuthRepository({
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
  Future<String> sendSmsCode(String phone) async => '654321';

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

class _FakeChatRoomRepository implements ChatRoomRepositoryClient {
  @override
  String get endpoint => 'ws://127.0.0.1:7000/chat_room/ws';

  @override
  Stream<ChatRoomRepositoryEvent> get events =>
      const Stream<ChatRoomRepositoryEvent>.empty();

  @override
  Future<void> connect() async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> sendMessage(String content) async {}

  @override
  Future<void> sendPing() async {}
}

AuthUserProfile _profile({
  required String userId,
  required String phone,
  required bool hasPassword,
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
