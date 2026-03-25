import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/controller/auth_controller.dart';
import 'package:flash_im_playground/scenes/auth/controller/auth_view_state.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';

void main() {
  test('AuthController 初始化无会话时进入登录态', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(hasSessionValue: false),
    );

    await controller.initialize();

    expect(controller.state.stage, AuthStage.login);
    controller.dispose();
  });

  test('AuthController 发送验证码成功后进入倒计时', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        smsCode: '654321',
      ),
    );

    await controller.initialize();
    await controller.sendSmsCode('13800138000');

    expect(controller.state.countdownSeconds, 60);
    expect(controller.state.debugSmsCode, '654321');
    expect(controller.state.stage, AuthStage.login);
    controller.dispose();
  });

  test('AuthController 登录成功后切换到资料态', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        profile: const AuthUserProfile(
          userId: 'user-1',
          nickname: '13800138000',
          avatar: 'https://static.flashim.example.com/avatar/default.png',
          phone: '13800138000',
        ),
      ),
    );

    await controller.initialize();
    await controller.login('13800138000', '654321');

    expect(controller.state.stage, AuthStage.profile);
    expect(controller.state.profile?.userId, 'user-1');
    controller.dispose();
  });

  test('AuthController 退出登录后回到登录态', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      profile: const AuthUserProfile(
        userId: 'user-1',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );
    final controller = AuthController(repository: repository);

    await controller.initialize();
    await controller.login('13800138000', '654321');
    await controller.logout();

    expect(controller.state.stage, AuthStage.login);
    expect(repository.logoutCallCount, 1);
    controller.dispose();
  });

  test('AuthController 初始化已有会话且资料有效时进入资料态', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: true,
        profile: const AuthUserProfile(
          userId: 'user-8',
          nickname: '13800138008',
          avatar: 'https://static.flashim.example.com/avatar/default.png',
          phone: '13800138008',
        ),
      ),
    );

    await controller.initialize();

    expect(controller.state.stage, AuthStage.profile);
    expect(controller.state.profile?.userId, 'user-8');
    controller.dispose();
  });

  test('AuthController 初始化时会话失效后清理并回到登录态', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: true,
      fetchProfileError: StateError('expired'),
    );
    final controller = AuthController(repository: repository);

    await controller.initialize();

    expect(controller.state.stage, AuthStage.login);
    expect(controller.state.errorMessage, '登录状态已失效，请重新登录。');
    expect(repository.logoutCallCount, 1);
    controller.dispose();
  });

  test('AuthController 非法手机号发送验证码时直接提示错误且不发请求', () async {
    final repository = _FakeAuthRepository(hasSessionValue: false);
    final controller = AuthController(repository: repository);
    await controller.initialize();

    await controller.sendSmsCode('123');

    expect(controller.state.errorMessage, '请输入合法的 11 位手机号。');
    expect(repository.sendSmsCodeCallCount, 0);
    controller.dispose();
  });

  test('AuthController 非法验证码登录时直接提示错误且不发请求', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      profile: const AuthUserProfile(
        userId: 'user-1',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );
    final controller = AuthController(repository: repository);
    await controller.initialize();

    await controller.login('13800138000', '123');

    expect(controller.state.errorMessage, '请输入 6 位验证码。');
    expect(repository.loginCallCount, 0);
    controller.dispose();
  });

  test('AuthController 发送验证码失败时展示错误', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        sendSmsError: StateError('sms failed'),
      ),
    );
    await controller.initialize();

    await controller.sendSmsCode('13800138000');

    expect(controller.state.errorMessage, '验证码发送失败，请稍后重试。');
    expect(controller.state.isSendingCode, isFalse);
    controller.dispose();
  });

  test('AuthController 倒计时期间重复发送验证码会被忽略', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      smsCode: '654321',
    );
    final controller = AuthController(repository: repository);
    await controller.initialize();

    await controller.sendSmsCode('13800138000');
    await controller.sendSmsCode('13800138000');

    expect(repository.sendSmsCodeCallCount, 1);
    controller.dispose();
  });

  test('AuthController 登录失败时恢复提交状态并展示错误', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        loginError: StateError('login failed'),
      ),
    );
    await controller.initialize();

    await controller.login('13800138000', '654321');

    expect(controller.state.stage, AuthStage.login);
    expect(controller.state.isSubmitting, isFalse);
    expect(controller.state.errorMessage, '登录失败，请检查验证码后重试。');
    controller.dispose();
  });

  test('AuthController 登录前会裁剪手机号和验证码空白', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      profile: const AuthUserProfile(
        userId: 'user-1',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
      ),
    );
    final controller = AuthController(repository: repository);
    await controller.initialize();

    await controller.login(' 13800138000 ', ' 654321 ');

    expect(repository.lastLoginPhone, '13800138000');
    expect(repository.lastLoginCode, '654321');
    controller.dispose();
  });
}

class _FakeAuthRepository implements AuthRepositoryClient {
  _FakeAuthRepository({
    required this.hasSessionValue,
    this.smsCode = '654321',
    this.profile,
    this.fetchProfileError,
    this.sendSmsError,
    this.loginError,
  });

  final bool hasSessionValue;
  final String smsCode;
  final AuthUserProfile? profile;
  final Object? fetchProfileError;
  final Object? sendSmsError;
  final Object? loginError;
  int logoutCallCount = 0;
  int sendSmsCodeCallCount = 0;
  int loginCallCount = 0;
  String? lastLoginPhone;
  String? lastLoginCode;

  @override
  Future<AuthUserProfile> fetchProfile() async {
    if (fetchProfileError case final error?) {
      throw error;
    }
    return profile!;
  }

  @override
  Future<bool> hasSession() async => hasSessionValue;

  @override
  Future<AuthUserProfile> login(String phone, String code) async {
    loginCallCount += 1;
    lastLoginPhone = phone;
    lastLoginCode = code;
    if (loginError case final error?) {
      throw error;
    }
    return profile!;
  }

  @override
  Future<void> logout() async {
    logoutCallCount += 1;
  }

  @override
  Future<String> sendSmsCode(String phone) async {
    sendSmsCodeCallCount += 1;
    if (sendSmsError case final error?) {
      throw error;
    }
    return smsCode;
  }
}
