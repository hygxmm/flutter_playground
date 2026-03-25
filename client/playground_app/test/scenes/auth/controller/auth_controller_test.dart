import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/controller/auth_controller.dart';
import 'package:flash_im_playground/scenes/auth/controller/auth_view_state.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_login_session.dart';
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

  test('AuthController 验证码登录成功且已设密码后切换到资料态', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      smsLoginSession: _session(profile: _profile(hasPassword: true)),
    );
    final controller = AuthController(repository: repository);

    await controller.initialize();
    await controller.loginWithSms('13800138000', '654321');

    expect(controller.state.stage, AuthStage.profile);
    expect(controller.state.profile?.userId, 'user-1');
    expect(repository.lastSmsLoginPhone, '13800138000');
    expect(repository.lastSmsLoginCode, '654321');
    controller.dispose();
  });

  test('AuthController 验证码登录后要求设密时切换到设密态', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        smsLoginSession: _session(
          profile: _profile(hasPassword: false),
          mustSetPassword: true,
        ),
      ),
    );

    await controller.initialize();
    await controller.loginWithSms('13800138000', '654321');

    expect(controller.state.stage, AuthStage.setPassword);
    expect(controller.state.profile?.hasPassword, isFalse);
    controller.dispose();
  });

  test('AuthController 密码登录前会裁剪手机号和密码空白', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      passwordLoginSession: _session(profile: _profile(hasPassword: true)),
    );
    final controller = AuthController(repository: repository);

    await controller.initialize();
    controller.switchLoginMode(AuthLoginMode.password);
    await controller.loginWithPassword(' 13800138000 ', ' Abc12345 ');

    expect(controller.state.stage, AuthStage.profile);
    expect(repository.lastPasswordLoginPhone, '13800138000');
    expect(repository.lastPasswordLoginPassword, 'Abc12345');
    controller.dispose();
  });

  test('AuthController 首次设密成功后进入资料态', () async {
    final repository = _FakeAuthRepository(
      hasSessionValue: false,
      smsLoginSession: _session(
        profile: _profile(hasPassword: false),
        mustSetPassword: true,
      ),
    );
    final controller = AuthController(repository: repository);

    await controller.initialize();
    await controller.loginWithSms('13800138000', '654321');
    await controller.submitPasswordSetup('Abc12345', 'Abc12345');

    expect(controller.state.stage, AuthStage.profile);
    expect(controller.state.profile?.hasPassword, isTrue);
    expect(repository.lastSetPassword, 'Abc12345');
    controller.dispose();
  });

  test('AuthController 初始化已有会话但未设密码时进入设密态', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: true,
        profile: _profile(
          userId: 'user-8',
          phone: '13800138008',
          hasPassword: false,
        ),
      ),
    );

    await controller.initialize();

    expect(controller.state.stage, AuthStage.setPassword);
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
    final repository = _FakeAuthRepository(hasSessionValue: false);
    final controller = AuthController(repository: repository);
    await controller.initialize();

    await controller.loginWithSms('13800138000', '123');

    expect(controller.state.errorMessage, '请输入 6 位验证码。');
    expect(repository.smsLoginCallCount, 0);
    controller.dispose();
  });

  test('AuthController 非法密码登录时直接提示错误且不发请求', () async {
    final repository = _FakeAuthRepository(hasSessionValue: false);
    final controller = AuthController(repository: repository);
    await controller.initialize();
    controller.switchLoginMode(AuthLoginMode.password);

    await controller.loginWithPassword('13800138000', '1234567');

    expect(controller.state.errorMessage, '密码长度需为 8 到 32 位。');
    expect(repository.passwordLoginCallCount, 0);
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

  test('AuthController 验证码登录失败时恢复提交状态并展示错误', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        smsLoginError: StateError('login failed'),
      ),
    );
    await controller.initialize();

    await controller.loginWithSms('13800138000', '654321');

    expect(controller.state.stage, AuthStage.login);
    expect(controller.state.isSubmitting, isFalse);
    expect(controller.state.errorMessage, '登录失败，请检查验证码后重试。');
    controller.dispose();
  });

  test('AuthController 密码登录失败时恢复提交状态并展示错误', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        passwordLoginError: StateError('password login failed'),
      ),
    );
    await controller.initialize();
    controller.switchLoginMode(AuthLoginMode.password);

    await controller.loginWithPassword('13800138000', 'Abc12345');

    expect(controller.state.stage, AuthStage.login);
    expect(controller.state.isSubmitting, isFalse);
    expect(controller.state.errorMessage, '密码登录失败，请检查手机号和密码后重试。');
    controller.dispose();
  });

  test('AuthController 设密失败时保留设密态并展示错误', () async {
    final controller = AuthController(
      repository: _FakeAuthRepository(
        hasSessionValue: false,
        smsLoginSession: _session(
          profile: _profile(hasPassword: false),
          mustSetPassword: true,
        ),
        setPasswordError: StateError('set password failed'),
      ),
    );
    await controller.initialize();
    await controller.loginWithSms('13800138000', '654321');

    await controller.submitPasswordSetup('Abc12345', 'Abc12345');

    expect(controller.state.stage, AuthStage.setPassword);
    expect(controller.state.isSubmitting, isFalse);
    expect(controller.state.errorMessage, '设置密码失败，请稍后重试。');
    controller.dispose();
  });
}

AuthUserProfile _profile({
  String userId = 'user-1',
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

class _FakeAuthRepository implements AuthRepositoryClient {
  _FakeAuthRepository({
    required this.hasSessionValue,
    this.smsCode = '654321',
    this.profile,
    this.smsLoginSession,
    this.passwordLoginSession,
    this.fetchProfileError,
    this.sendSmsError,
    this.smsLoginError,
    this.passwordLoginError,
    this.setPasswordError,
  });

  final bool hasSessionValue;
  final String smsCode;
  AuthUserProfile? profile;
  final AuthLoginSession? smsLoginSession;
  final AuthLoginSession? passwordLoginSession;
  final Object? fetchProfileError;
  final Object? sendSmsError;
  final Object? smsLoginError;
  final Object? passwordLoginError;
  final Object? setPasswordError;

  int logoutCallCount = 0;
  int sendSmsCodeCallCount = 0;
  int smsLoginCallCount = 0;
  int passwordLoginCallCount = 0;
  String? lastSmsLoginPhone;
  String? lastSmsLoginCode;
  String? lastPasswordLoginPhone;
  String? lastPasswordLoginPassword;
  String? lastSetPassword;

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
  Future<AuthLoginSession> loginWithPassword(
    String phone,
    String password,
  ) async {
    passwordLoginCallCount += 1;
    lastPasswordLoginPhone = phone;
    lastPasswordLoginPassword = password;
    if (passwordLoginError case final error?) {
      throw error;
    }
    return passwordLoginSession ??
        AuthLoginSession(profile: profile!, mustSetPassword: false);
  }

  @override
  Future<AuthLoginSession> loginWithSms(String phone, String code) async {
    smsLoginCallCount += 1;
    lastSmsLoginPhone = phone;
    lastSmsLoginCode = code;
    if (smsLoginError case final error?) {
      throw error;
    }
    return smsLoginSession ??
        AuthLoginSession(profile: profile!, mustSetPassword: false);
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

  @override
  Future<void> setPassword(String password) async {
    lastSetPassword = password;
    if (setPasswordError case final error?) {
      throw error;
    }
    final currentProfile = profile;
    if (currentProfile != null) {
      profile = currentProfile.copyWith(hasPassword: true);
    }
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}

AuthLoginSession _session({
  required AuthUserProfile profile,
  bool mustSetPassword = false,
}) {
  return AuthLoginSession(profile: profile, mustSetPassword: mustSetPassword);
}
