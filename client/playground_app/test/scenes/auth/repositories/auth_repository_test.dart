import 'package:flutter_test/flutter_test.dart';

import 'package:flash_im_playground/scenes/auth/entities/auth_login_result.dart';
import 'package:flash_im_playground/scenes/auth/entities/auth_user_profile.dart';
import 'package:flash_im_playground/scenes/auth/network/auth_api.dart';
import 'package:flash_im_playground/scenes/auth/repositories/auth_repository.dart';
import 'package:flash_im_playground/scenes/auth/services/auth_token_store.dart';

void main() {
  test('AuthRepository 验证码登录成功后保存 token 并返回会话资料', () async {
    final tokenStore = _MemoryAuthTokenStore();
    final api = _FakeAuthApi(
      smsLoginResult: const AuthLoginResult(
        token: 'jwt-token',
        userId: 'user-9',
        mustSetPassword: true,
      ),
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
        hasPassword: false,
      ),
    );
    final repository = AuthRepository(api: api, tokenStore: tokenStore);

    final session = await repository.loginWithSms('13800138009', '654321');

    expect(tokenStore.token, 'jwt-token');
    expect(session.profile.userId, 'user-9');
    expect(session.mustSetPassword, isTrue);
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 密码登录成功后保存 token 并返回会话资料', () async {
    final tokenStore = _MemoryAuthTokenStore();
    final api = _FakeAuthApi(
      passwordLoginResult: const AuthLoginResult(
        token: 'jwt-token',
        userId: 'user-7',
        mustSetPassword: false,
      ),
      profile: const AuthUserProfile(
        userId: 'user-7',
        nickname: '13800138007',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138007',
        hasPassword: true,
      ),
    );
    final repository = AuthRepository(api: api, tokenStore: tokenStore);

    final session = await repository.loginWithPassword(
      '13800138007',
      'Password123',
    );

    expect(tokenStore.token, 'jwt-token');
    expect(session.profile.userId, 'user-7');
    expect(session.mustSetPassword, isFalse);
  });

  test('AuthRepository 能根据本地 token 判断是否存在会话', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = 'jwt-token';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    expect(await repository.hasSession(), isTrue);
  });

  test('AuthRepository 对空白 token 视为无会话', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = '   ';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    expect(await repository.hasSession(), isFalse);
  });

  test('AuthRepository 登录后拉取资料失败时会清除 token 并继续抛错', () async {
    final tokenStore = _MemoryAuthTokenStore();
    final api = _FakeAuthApi(
      smsLoginResult: const AuthLoginResult(
        token: 'jwt-token',
        userId: 'user-9',
        mustSetPassword: true,
      ),
      fetchProfileError: StateError('profile failed'),
    );
    final repository = AuthRepository(api: api, tokenStore: tokenStore);

    await expectLater(
      repository.loginWithSms('13800138009', '654321'),
      throwsA(isA<StateError>()),
    );

    expect(tokenStore.token, isNull);
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 会把发送验证码请求委托给接口层', () async {
    final api = _FakeAuthApi(
      smsCode: '123456',
      profile: const AuthUserProfile(
        userId: 'user-1',
        nickname: '13800138000',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138000',
        hasPassword: false,
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    final code = await repository.sendSmsCode('13800138000');

    expect(code, '123456');
    expect(api.lastSmsPhone, '13800138000');
  });

  test('AuthRepository 会把获取资料请求委托给接口层', () async {
    final api = _FakeAuthApi(
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
        hasPassword: true,
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    final profile = await repository.fetchProfile();

    expect(profile.userId, 'user-9');
    expect(api.fetchProfileCallCount, 1);
  });

  test('AuthRepository 退出登录时会清除 token', () async {
    final tokenStore = _MemoryAuthTokenStore()..token = 'jwt-token';
    final repository = AuthRepository(
      api: _FakeAuthApi.empty(),
      tokenStore: tokenStore,
    );

    await repository.logout();

    expect(tokenStore.token, isNull);
  });

  test('AuthRepository 会把设密请求委托给接口层', () async {
    final api = _FakeAuthApi(
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
        hasPassword: true,
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    await repository.setPassword('Password123');

    expect(api.lastSetPassword, 'Password123');
  });

  test('AuthRepository 会把改密请求委托给接口层', () async {
    final api = _FakeAuthApi(
      profile: const AuthUserProfile(
        userId: 'user-9',
        nickname: '13800138009',
        avatar: 'https://static.flashim.example.com/avatar/default.png',
        phone: '13800138009',
        hasPassword: true,
      ),
    );
    final repository = AuthRepository(
      api: api,
      tokenStore: _MemoryAuthTokenStore(),
    );

    await repository.changePassword(
      currentPassword: 'Password123',
      newPassword: 'Password456',
    );

    expect(api.lastCurrentPassword, 'Password123');
    expect(api.lastNewPassword, 'Password456');
  });
}

class _FakeAuthApi implements AuthApiClient {
  _FakeAuthApi({
    this.smsLoginResult,
    this.passwordLoginResult,
    this.profile,
    this.fetchProfileError,
    this.smsCode = '654321',
  });

  _FakeAuthApi.empty()
    : smsLoginResult = null,
      passwordLoginResult = null,
      profile = null,
      fetchProfileError = null,
      smsCode = '654321';

  final AuthLoginResult? smsLoginResult;
  final AuthLoginResult? passwordLoginResult;
  final AuthUserProfile? profile;
  final Object? fetchProfileError;
  final String smsCode;
  int fetchProfileCallCount = 0;
  String? lastSmsPhone;
  String? lastSetPassword;
  String? lastCurrentPassword;
  String? lastNewPassword;

  @override
  Future<AuthUserProfile> fetchProfile() async {
    fetchProfileCallCount += 1;
    if (fetchProfileError case final error?) {
      throw error;
    }
    return profile!;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    lastCurrentPassword = currentPassword;
    lastNewPassword = newPassword;
  }

  @override
  Future<AuthLoginResult> loginWithPassword({
    required String phone,
    required String password,
  }) async {
    return passwordLoginResult!;
  }

  @override
  Future<AuthLoginResult> loginWithSms({
    required String phone,
    required String code,
  }) async {
    return smsLoginResult!;
  }

  @override
  Future<String> requestSmsCode(String phone) async {
    lastSmsPhone = phone;
    return smsCode;
  }

  @override
  Future<void> setPassword(String password) async {
    lastSetPassword = password;
  }
}

class _MemoryAuthTokenStore implements AuthTokenStore {
  String? token;

  @override
  Future<void> clearToken() async {
    token = null;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String nextToken) async {
    token = nextToken;
  }
}
