import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';
import 'package:flash_im_playground/scenes/chat_room/repositories/chat_room_repository.dart';
import 'package:flash_im_playground/scenes/im_playground/page/im_playground_page.dart';

void main() {
  testWidgets('ImPlaygroundPage 无会话时展示登录，登录后进入聊天室与我的双 tab', (tester) async {
    final authRepository = _FakeAuthRepository(
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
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

    expect(find.text('聊天室'), findsWidgets);
    expect(find.text('我的'), findsOneWidget);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();

    expect(find.text('13800138009'), findsWidgets);
    expect(find.text('user-9'), findsOneWidget);
  });

  testWidgets('ImPlaygroundPage 退出登录后回到登录页', (tester) async {
    final authRepository = _FakeAuthRepository(
      profile: const AuthUserProfile(
        userId: 'user-10',
        nickname: '夜航',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138010',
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
      '13800138010',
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

  testWidgets('ImPlaygroundPage 已有会话时直接进入主壳层', (tester) async {
    final authRepository = _FakeAuthRepository(
      hasSessionValue: true,
      profile: const AuthUserProfile(
        userId: 'user-11',
        nickname: '回声',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138011',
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

    expect(find.text('聊天室'), findsWidgets);
    expect(find.text('手机号登录'), findsNothing);
  });
}

class _FakeAuthRepository implements AuthRepositoryClient {
  _FakeAuthRepository({required this.profile, this.hasSessionValue = false});

  final AuthUserProfile profile;
  final bool hasSessionValue;
  int logoutCallCount = 0;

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
  Future<String> sendSmsCode(String phone) async => '654321';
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
